@tool
extends McpTestSuite

const RoadMap := preload("res://world/road_map.gd")
const WorldScene := preload("res://world/world.tscn")

func suite_name() -> String:
	return "world"

func test_distance_to_road() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	assert_eq(RoadMap.distance_to_road(Vector2(0, 0)), 0.0)
	assert_eq(RoadMap.distance_to_road(Vector2(10, 30)), 10.0)
	assert_eq(RoadMap.distance_to_road(Vector2(260, 0)), 20.0)

func test_layout() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var world: Node = track(WorldScene.instantiate())
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(world)
	var obstacles := tree.get_nodes_in_group(&"obstacle")
	assert_gt(obstacles.size(), 0)
	assert_eq(tree.get_nodes_in_group(&"wall").size(), 4)
	for body: Node3D in obstacles:
		var distance: float = RoadMap.distance_to_road(Vector2(body.position.x, body.position.z))
		assert_true(distance >= 8.0, "przeszkoda na drodze: %s" % body.position)

func test_centre_line_is_dashed_and_visual_only() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var world: Node = track(WorldScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(world)
	var line := world.get_node_or_null("CentreLine")
	assert_true(line != null, "brak linii środkowej")
	if line == null:
		return
	assert_gt(line.get_child_count(), 60)
	assert_true(line.find_children("*", "CollisionObject3D", true, false).is_empty())
	for dash: MeshInstance3D in line.get_children():
		var spot := Vector2(dash.position.x, dash.position.z)
		assert_true(is_zero_approx(RoadMap.distance_to_road(spot)), "kreska poza osią: %s" % spot)
		assert_false(dash.is_in_group(&"obstacle"))
		var size: Vector2 = (dash.mesh as PlaneMesh).size
		# kreska leży wzdłuż drogi: długim bokiem w kierunku swojej osi
		var along_z: bool = spot.x in RoadMap.LINES
		assert_eq(size.y > size.x, along_z, "zła orientacja: %s" % spot)
