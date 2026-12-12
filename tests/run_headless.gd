extends SceneTree

func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT) # root musi być już w drzewie

func _run() -> void:
	var runner := McpTestRunner.new()
	var broken: Array[String] = []
	for file: String in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script := load("res://tests/" + file) as GDScript
		if script == null or not script.can_instantiate():
			broken.append(file)
			continue
		runner.run_suite(script.new() as McpTestSuite)
	var results: Dictionary = runner.get_results(false)
	print("passed=%d failed=%d skipped=%d" % [results.passed, results.failed, results.skipped])
	# get_results() dodaje klucz "failures" tylko, gdy coś nie przeszło
	for failure: Dictionary in results.get("failures", []):
		print("FAIL %s.%s: %s" % [failure.suite, failure.test, failure.message])
	for file: String in broken:
		print("FAIL (nie ładuje się): ", file)
	quit(1 if results.failed > 0 or results.total == 0 or not broken.is_empty() else 0)
