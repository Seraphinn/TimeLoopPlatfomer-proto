extends Node

## Lanceur de tests headless utilisé par la CI (et utilisable en local) :
##   godot --headless --path . res://tests/test_runner.tscn
##
## 1. charge tous les scripts .gd du projet (erreurs de parse) ;
## 2. charge et instancie toutes les scènes .tscn (ressources cassées) ;
## 3. fait tourner la scène principale et les SMOKE_SCENES quelques
##    secondes de jeu simulé (erreurs à l'exécution) ;
## 4. lance les tests unitaires de tests/unit/test_*.gd.
## Le code de sortie vaut 0 si tout passe, 1 sinon.

const UNIT_TEST_DIR := "res://tests/unit"
const IGNORED_DIRS := ["res://.godot", "res://addons", "res://.git", "res://tests"]
## Scènes jouables à faire tourner en plus de la scène principale.
const SMOKE_SCENES := ["res://world.tscn", "res://rooms_test.tscn"]
const SMOKE_FRAMES := 180
## Durée max avant d'abandonner (évite un job CI bloqué).
const WATCHDOG_SECONDS := 480.0

var _errors: PackedStringArray = []
var _counter: Logger
var _passed: int = 0


func _ready() -> void:
	_counter = load("res://tests/error_counter.gd").new()
	OS.add_logger(_counter)

	var watchdog := get_tree().create_timer(WATCHDOG_SECONDS, true, false, true)
	watchdog.timeout.connect(_on_watchdog_timeout)

	# La boucle temporelle rechargerait la scène courante (= ce lanceur).
	var time_loop := get_node_or_null("/root/TimeLoop")
	if time_loop != null:
		time_loop.running = false

	await _run_all()


func _run_all() -> void:
	_section("Scripts")
	for path in _find_files("res://", "gd"):
		_check_script(path)

	_section("Scènes")
	for path in _find_files("res://", "tscn"):
		_check_scene(path)

	_section("Smoke tests (scènes jouées %d frames)" % SMOKE_FRAMES)
	var to_play: Array[String] = []
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if not main_scene.is_empty():
		to_play.append(main_scene)
	for path in SMOKE_SCENES:
		if ResourceLoader.exists(path) and not to_play.has(path):
			to_play.append(path)
	for path in to_play:
		await _play_scene(path)

	_section("Tests unitaires")
	for path in _find_files(UNIT_TEST_DIR, "gd"):
		if path.get_file().begins_with("test_"):
			await _run_test_file(path)

	_collect_engine_errors("fin des tests")

	print("")
	if _errors.is_empty():
		print("RESULTAT : OK (%d vérifications réussies)" % _passed)
		get_tree().quit(0)
	else:
		print("RESULTAT : ECHEC (%d problème(s))" % _errors.size())
		for error in _errors:
			print("  - " + error)
		get_tree().quit(1)


func _on_watchdog_timeout() -> void:
	print("RESULTAT : ECHEC (délai de %d s dépassé, un test est bloqué)" % WATCHDOG_SECONDS)
	get_tree().quit(1)


func _check_script(path: String) -> void:
	var script := load(path) as Script
	if script == null:
		_fail(path, "le script ne se charge pas")
	elif not script.can_instantiate():
		_fail(path, "le script contient des erreurs")
	else:
		_ok(path)
	_collect_engine_errors(path)


func _check_scene(path: String) -> void:
	var packed := load(path) as PackedScene
	if packed == null or not packed.can_instantiate():
		_fail(path, "la scène ne se charge pas")
		_collect_engine_errors(path)
		return

	var instance := packed.instantiate()
	if instance == null:
		_fail(path, "la scène ne s'instancie pas")
	else:
		instance.free()
		_ok(path)
	_collect_engine_errors(path)


func _play_scene(path: String) -> void:
	var packed := load(path) as PackedScene
	if packed == null:
		_fail(path, "scène introuvable pour le smoke test")
		return

	var instance := packed.instantiate()
	add_child(instance)
	for i in SMOKE_FRAMES:
		await get_tree().physics_frame
	instance.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	if _collect_engine_errors("smoke " + path) == 0:
		_ok("smoke " + path)


func _run_test_file(path: String) -> void:
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_fail(path, "fichier de test invalide")
		_collect_engine_errors(path)
		return

	for method in script.get_script_method_list():
		var method_name: String = method["name"]
		if not method_name.begins_with("test_"):
			continue

		var test = script.new()
		test.host = self
		await test.call(method_name)
		test.cleanup()
		await get_tree().process_frame

		var label := "%s::%s" % [path.get_file(), method_name]
		var engine_errors := _collect_engine_errors(label)
		if not test._failures.is_empty():
			for failure in test._failures:
				_fail(label, failure)
		elif engine_errors == 0:
			_ok(label)


func _collect_engine_errors(context: String) -> int:
	var errors: PackedStringArray = _counter.call("take")
	for error in errors:
		_fail(context, "erreur moteur : " + error)
	return errors.size()


func _find_files(root: String, extension: String) -> Array[String]:
	var result: Array[String] = []
	var dir := DirAccess.open(root)
	if dir == null:
		return result

	for sub in dir.get_directories():
		var sub_path := root.path_join(sub)
		if sub.begins_with(".") or IGNORED_DIRS.has(sub_path):
			continue
		result.append_array(_find_files(sub_path, extension))

	for file in dir.get_files():
		if file.get_extension() == extension:
			result.append(root.path_join(file))

	result.sort()
	return result


func _section(title: String) -> void:
	print("")
	print("== %s ==" % title)


func _ok(label: String) -> void:
	_passed += 1
	print("  ok   " + label)


func _fail(label: String, reason: String) -> void:
	_errors.append("%s : %s" % [label, reason])
	print("  FAIL %s : %s" % [label, reason])
