extends SceneTree

const TESTS_DIR := "res://tests"

func _initialize() -> void:
	# root musi być już w drzewie; w klatce fizyki move_and_slide() ma stały krok, więc testy
	# mogą synchronicznie symulować jazdę
	physics_frame.connect(_run, CONNECT_ONE_SHOT)

func _run() -> void:
	var suites: Array[McpTestSuite] = []
	var broken: Array[String] = []
	for path: String in _find_test_files(TESTS_DIR):
		var file := path.trim_prefix(TESTS_DIR + "/")
		var script := load(path) as GDScript
		if script == null or not script.can_instantiate():
			broken.append("FAIL (nie ładuje się): " + file)
			continue
		var suite: Variant = script.new()
		if not suite is McpTestSuite:
			broken.append("FAIL (nie dziedziczy po McpTestSuite): " + file)
		elif not _has_tests(suite):
			broken.append("FAIL (brak metod test_): " + file)
		else:
			suites.append(suite)
	# run_suites (nie run_suite) wywołuje suite_setup/suite_teardown; każde wywołanie
	# czyści wyniki, więc tylko jedno dla wszystkich zestawów
	var runner := McpTestRunner.new()
	var results: Dictionary = runner.run_suites(suites)
	print("passed=%d failed=%d skipped=%d" % [results.passed, results.failed, results.skipped])
	# klucz "failures" istnieje tylko, gdy coś nie przeszło
	for failure: Dictionary in results.get("failures", []):
		print("FAIL %s.%s: %s" % [failure.suite, failure.test, failure.message])
	for message: String in broken:
		print(message)
	quit(1 if results.failed > 0 or results.total == 0 or not broken.is_empty() else 0)

## Jak test_run w edytorze: z podkatalogami, bez ukrytych i tych z .gdignore.
func _find_test_files(dir: String) -> Array[String]:
	var found: Array[String] = []
	if FileAccess.file_exists(dir.path_join(".gdignore")):
		return found
	for file: String in DirAccess.get_files_at(dir):
		if file.begins_with("test_") and file.ends_with(".gd"):
			found.append(dir.path_join(file))
	for subdir: String in DirAccess.get_directories_at(dir):
		if not subdir.begins_with("."):
			found.append_array(_find_test_files(dir.path_join(subdir)))
	return found

func _has_tests(suite: McpTestSuite) -> bool:
	return suite.get_method_list().any(
		func(method: Dictionary) -> bool: return str(method.name).begins_with("test_")
	)
