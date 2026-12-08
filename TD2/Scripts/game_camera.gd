extends Camera3D
class_name GameCamera

@export var follow_speed: float = 10.0
@export var trauma_decay: float = 2.0
@export var max_shake_offset: float = 0.5

var player: Node3D
var offset: Vector3
var trauma: float = 0.0

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	if player:
		offset = global_position - player.global_position

func add_trauma(amount: float) -> void:
	trauma = clamp(trauma + amount, 0.0, 1.0)

func _process(delta: float) -> void:
	if player:
		var target_position: Vector3 = player.global_position + offset
		global_position = global_position.lerp(target_position, follow_speed * delta)
		
	if trauma > 0.0:
		var shake: float = trauma * trauma
		h_offset = randf_range(-1.0, 1.0) * max_shake_offset * shake
		v_offset = randf_range(-1.0, 1.0) * max_shake_offset * shake
		trauma = move_toward(trauma, 0.0, trauma_decay * delta)
	else:
		h_offset = 0.0
		v_offset = 0.0
