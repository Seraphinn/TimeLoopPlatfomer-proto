extends Logger

## Compte les erreurs moteur / script émises pendant les tests.
## Branché via OS.add_logger() par le lanceur de tests (Godot 4.5+).

var errors: PackedStringArray = []
var _mutex := Mutex.new()


func _log_error(
	function: String,
	file: String,
	line: int,
	code: String,
	rationale: String,
	_editor_notify: bool,
	error_type: int,
	_script_backtraces: Array[ScriptBacktrace]
) -> void:
	if error_type == ERROR_TYPE_WARNING:
		return

	var text := rationale if not rationale.is_empty() else code
	_mutex.lock()
	errors.append("%s:%d (%s) %s" % [file, line, function, text])
	_mutex.unlock()


func take() -> PackedStringArray:
	_mutex.lock()
	var copy := errors.duplicate()
	errors.clear()
	_mutex.unlock()
	return copy
