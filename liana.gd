
extends Area2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if body.has_method("register_liana"):
		body.register_liana(self)


func _on_body_exited(body: Node) -> void:
	if body.has_method("unregister_liana"):
		body.unregister_liana(self)
