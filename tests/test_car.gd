@tool
extends McpTestSuite

const CarScene: PackedScene = preload("res://car/car.tscn")
const Drivetrain := preload("res://car/drivetrain.gd")

func suite_name() -> String:
	return "car"

func _car() -> CharacterBody3D:
	var car: CharacterBody3D = track(CarScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(car)
	return car

## Długa ściana z licem na z = -10, w poprzek kierunku jazdy auta bez obrotu.
func _wall() -> void:
	var wall: StaticBody3D = track(StaticBody3D.new())
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400.0, 4.0, 1.0)
	collision.shape = box
	wall.add_child(collision)
	wall.position = Vector3(0.0, 2.0, -10.5)
	(Engine.get_main_loop() as SceneTree).root.add_child(wall)

## Prawdziwe kroki fizyki: runner uruchamia testy w klatce fizyki.
func _drive(car: CharacterBody3D, seconds: float) -> void:
	assert_true(Engine.is_in_physics_frame(), "test wymaga klatki fizyki")
	var delta: float = car.get_physics_process_delta_time()
	for i in roundi(seconds / delta):
		car._physics_process(delta)

## Pełny gaz na jedynce w ścianę; kąt w stopniach od uderzenia czołowego.
func _ram_wall(degrees_from_head_on: float) -> CharacterBody3D:
	var car := _car()
	car.rotation.y = deg_to_rad(degrees_from_head_on)
	car.set_gear(1)
	Input.action_press(&"throttle")
	_drive(car, 6.0)
	return car

func teardown() -> void:
	if Engine.is_editor_hint():
		return # edytor nie ma akcji projektu w InputMap
	Input.action_release(&"throttle")
	Input.action_release(&"clutch")

func test_throttle_in_first_gear_moves_car() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var car := _car()
	car.set_gear(1)
	Input.action_press(&"throttle")
	for i in 10:
		car._physics_process(0.1)
	assert_gt(car.speed_kmh(), 10.0)

func test_clutch_cuts_drive() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var car := _car()
	car.set_gear(1)
	Input.action_press(&"throttle")
	Input.action_press(&"clutch")
	car._physics_process(0.5)
	assert_eq(car.speed, 0.0)

func test_reverse_blocked_while_rolling_forward() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var car := _car()
	assert_true(car.blocked_gears().is_empty())
	car.speed = 10.0
	assert_eq(car.blocked_gears(), [-1] as Array[int])

func test_head_on_wall_hit_stops_and_reverse_gets_out() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	_wall()
	var car := _ram_wall(0.0)
	assert_true(absf(car.speed) < 0.1, "nie stanął: %f" % car.speed)
	assert_true(car.position.z > -10.0 and car.position.z < -7.0, "nie stoi przy ścianie: %s" % car.position)
	var stopped_at: float = car.position.z
	car.set_gear(-1)
	_drive(car, 2.0)
	assert_true(car.speed < -4.0, "nie cofa: %f" % car.speed)
	assert_gt(car.position.z, stopped_at + 3.0)

func test_nearly_head_on_wall_hit_stops() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	_wall()
	var car := _ram_wall(10.0)
	assert_true(absf(car.speed) < 0.1, "nie stanął: %f" % car.speed)

func test_angled_wall_contact_keeps_moving() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	_wall()
	for case: Vector2 in [Vector2(20.0, 2.0), Vector2(40.0, 4.0), Vector2(60.0, 5.0), Vector2(75.0, 5.0)]:
		var car := _ram_wall(case.x)
		assert_gt(car.speed, case.y, "%d stopni: %f m/s" % [case.x, car.speed])
		assert_true(car.position.x < -10.0, "%d stopni nie sunie wzdłuż ściany: %s" % [case.x, car.position])
		car.free() # kolejny przypadek startuje w tym samym miejscu
		Input.action_release(&"throttle")

## Słupek (walec) albo bryła (prostopadłościan) przed autem po prawej, zachodząca na jego bok o 0,3 m.
func _clip_obstacle(shape: Shape3D, half_width: float) -> void:
	var body: StaticBody3D = track(StaticBody3D.new())
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	body.position = Vector3(0.9 - 0.3 + half_width, 1.0, -12.0)
	(Engine.get_main_loop() as SceneTree).root.add_child(body)

func _post() -> CylinderShape3D:
	var post := CylinderShape3D.new()
	post.radius = 0.25
	post.height = 3.0
	return post

## Rozpędzone na trójce auto jedzie z gazem przez 2 s; przeszkoda stoi 12 m przed nim.
func _drive_at_speed() -> CharacterBody3D:
	var car := _car()
	car.set_gear(3)
	car.speed = 12.0
	Input.action_press(&"throttle")
	_drive(car, 2.0)
	return car

func test_clipping_post_keeps_moving() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	_clip_obstacle(_post(), 0.25)
	var car := _drive_at_speed()
	assert_gt(car.speed, 5.0, "słupek zatrzymał auto: %f m/s" % car.speed)
	assert_true(car.position.z < -16.0, "nie minął słupka: %s" % car.position)

func test_clipping_block_corner_keeps_moving() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var block := BoxShape3D.new()
	block.size = Vector3(2.0, 2.0, 2.0)
	_clip_obstacle(block, 1.0)
	var car := _drive_at_speed()
	assert_gt(car.speed, 5.0, "róg bryły zatrzymał auto: %f m/s" % car.speed)
	assert_true(car.position.z < -16.0, "nie minął bryły: %s" % car.position)

func test_head_on_post_hit_stops() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	_clip_obstacle(_post(), -0.6) # środek słupka na osi auta
	var car := _drive_at_speed()
	assert_true(absf(car.speed) < 0.1, "nie stanął: %f" % car.speed)

## Ściana o licu z normalną normal; lico leży o distance od środka auta, przeciwnie do normalnej.
func _wall_facing(normal: Vector3, distance: float) -> void:
	var wall: StaticBody3D = track(StaticBody3D.new())
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(40.0, 4.0, 1.0)
	collision.shape = box
	wall.add_child(collision)
	wall.position = Vector3(0.0, 1.0, 0.0) - normal * (distance + 0.5)
	wall.rotation.y = atan2(normal.x, normal.z)
	(Engine.get_main_loop() as SceneTree).root.add_child(wall)

## W jednym kroku: najpierw otarcie o ścianę z prawej, potem mocniejsze uderzenie w skośną z przodu.
func test_contact_drag_uses_hardest_of_all_contacts() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var graze := Vector3(-cos(deg_to_rad(15.0)), 0.0, sin(deg_to_rad(15.0)))
	var hard := Vector3(-sin(deg_to_rad(30.0)), 0.0, cos(deg_to_rad(30.0)))
	# 1.232 i 1.845 to zasięg bryły auta w stronę każdej ze ścian; reszta to prześwit
	_wall_facing(graze, 1.232 + 0.02)
	_wall_facing(hard, 1.845 + 0.15)
	var car := _car()
	car.speed = 30.0
	var delta: float = car.get_physics_process_delta_time()
	car._physics_process(delta)
	var count: int = car.get_slide_collision_count()
	assert_true(count >= 2, "za mało kontaktów: %d" % count)
	if count < 2:
		return
	assert_true(car.get_slide_collision(0).get_normal().is_equal_approx(graze), "pierwszy kontakt: %s" % car.get_slide_collision(0).get_normal())
	assert_true(car.get_slide_collision(1).get_normal().is_equal_approx(hard), "drugi kontakt: %s" % car.get_slide_collision(1).get_normal())
	var coasted: float = Drivetrain.step(30.0, 0, false, false, false, delta)
	var expected: float = Drivetrain.speed_after_contact(coasted, car.get_real_velocity().length(), cos(deg_to_rad(30.0)), delta)
	assert_true(absf(car.speed - expected) < 0.01, "speed=%f, oczekiwane %f" % [car.speed, expected])
