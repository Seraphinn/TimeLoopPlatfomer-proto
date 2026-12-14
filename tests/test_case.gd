extends RefCounted

## Classe de base des tests unitaires.
## Chaque méthode dont le nom commence par `test_` est lancée par
## tests/test_runner.gd. Les méthodes peuvent utiliser `await`.

var host: Node
var _failures: PackedStringArray = []
var _spawned: Array[Node] = []


## Ajoute un nœud à l'arbre de test ; il sera libéré après le test.
func spawn(node: Node) -> Node:
	host.add_child(node)
	_spawned.append(node)
	return node


## Instancie une scène et l'ajoute à l'arbre de test.
func spawn_scene(path: String) -> Node:
	var packed: PackedScene = load(path)
	return spawn(packed.instantiate())


func wait_physics_frames(count: int) -> void:
	for i in count:
		await host.get_tree().physics_frame


func assert_true(condition: bool, message: String = "") -> void:
	if not condition:
		_failures.append("attendu vrai : " + message)


func assert_false(condition: bool, message: String = "") -> void:
	if condition:
		_failures.append("attendu faux : " + message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		_failures.append("%s (obtenu %s, attendu %s)" % [message, str(actual), str(expected)])


func assert_between(value: float, low: float, high: float, message: String = "") -> void:
	if value < low or value > high:
		_failures.append("%s (%s hors de [%s, %s])" % [message, str(value), str(low), str(high)])


func cleanup() -> void:
	for node in _spawned:
		if is_instance_valid(node):
			node.queue_free()
	_spawned.clear()
