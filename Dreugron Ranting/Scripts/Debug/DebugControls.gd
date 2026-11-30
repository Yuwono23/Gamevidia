extends Node

@export var dummy_scene: PackedScene
@export var dummy_spawn: Node2D
@export var dummy_parent: Node2D
@export var fallback_spawn_position: Vector2 = Vector2(1000, 400)
@export var damage_per_hit: float = 25.0

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	if not event.pressed or event.echo:
		return
	match event.keycode:
		KEY_1:
			_spawn_dummy()
		KEY_2:
			_damage_all_player_units(damage_per_hit)
			print("[debug] damaged player units by ", damage_per_hit)
		KEY_3:
			_kill_all_player_units()
			print("[debug] killed all player units")
		KEY_4:
			_damage_all_enemies(damage_per_hit)
			print("[debug] damaged enemies by ", damage_per_hit)

func _spawn_dummy() -> void:
	if dummy_scene == null:
		push_warning("debug_controls: dummy_scene not set")
		return
	var dummy := dummy_scene.instantiate()
	var parent: Node = dummy_parent if dummy_parent != null else get_tree().current_scene
	parent.add_child(dummy)
	var pos: Vector2 = dummy_spawn.global_position if dummy_spawn != null else fallback_spawn_position
	if dummy is Node2D:
		dummy.global_position = pos
	print("[debug] spawned dummy at ", pos)

func _damage_all_player_units(amount: float) -> void:
	for u in get_tree().get_nodes_in_group(&"player_units"):
		if u.has_method("take_damage"):
			u.take_damage(amount)

func _kill_all_player_units() -> void:
	for u in get_tree().get_nodes_in_group(&"player_units"):
		if u.has_method("take_damage"):
			u.take_damage(999999.0)

func _damage_all_enemies(amount: float) -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if e.has_method("take_damage"):
			e.take_damage(amount)
