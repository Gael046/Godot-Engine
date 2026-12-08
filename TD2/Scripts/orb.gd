extends Area3D
class_name Orb

@export var detection_radius: float = 6.0
@export var max_speed: float = 16.0
@export var acceleration: float = 25.0
@export var bob_speed: float = 4.0
@export var bob_height: float = 0.15

@onready var mesh: MeshInstance3D = $MeshInstance3D

var current_speed: float = 0.0
var time: float = 0.0
var base_mesh_y: float = 0.0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	
	if mesh:
		base_mesh_y = mesh.position.y
	scale = Vector3.ZERO
	var tween: Tween = create_tween()
	tween.tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _process(delta: float) -> void:
	time += delta
	if mesh:
		mesh.position.y = base_mesh_y + sin(time * bob_speed) * bob_height

func _physics_process(delta: float) -> void:
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if not player:
		return
		
	var distance: float = global_position.distance_to(player.global_position)
	if distance <= detection_radius:
		current_speed = move_toward(current_speed, max_speed, acceleration * delta)
		var direction: Vector3 = (player.global_position + Vector3.UP * 0.5 - global_position).normalized()
		global_position += direction * current_speed * delta

func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		GameManager.add_score(10)
		queue_free()
