@tool
extends McpTestSuite

const World := preload("res://world/world.gd")
const WorldScene := preload("res://world/world.tscn")

func suite_name() -> String:
	return "world"

func test_distance_to_road() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	assert_eq(World.distance_to_road(Vector2(0, 0)), 0.0)
	assert_eq(World.distance_to_road(Vector2(10, 0)), 10.0)
	assert_eq(World.distance_to_road(Vector2(-50, 0)), 50.0)

func test_layout() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var world: Node = track(WorldScene.instantiate())
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(world)
	var obstacles := tree.get_nodes_in_group(&"obstacle")
	assert_eq(obstacles.size(), 30)
	assert_eq(tree.get_nodes_in_group(&"wall").size(), 4)
	for body: Node3D in obstacles:
		var distance: float = World.distance_to_road(Vector2(body.position.x, body.position.z))
		assert_true(distance >= 8.0, "przeszkoda na drodze: %s" % body.position)
