extends CharacterBody3D
class_name Player

@export var speed: float = 10.0
@export var rotation_speed: float = 10.0
@export var joystick: TouchJoystick
@export var max_hp: int = 3
@export var knockback_force: float = 18.0
@export var knockback_friction: float = 60.0
@export var attack_vfx_scene: PackedScene

var hp: int
var knockback: Vector3 = Vector3.ZERO
var hit_material: StandardMaterial3D

@onready var model: Node3D = $Model
@onready var anim_tree: AnimationTree = find_child("AnimationTree")
@onready var mesh: MeshInstance3D = find_child("character")
@onready var hurt_sound: AudioStreamPlayer = $HurtSound

func _ready() -> void:
	hp = max_hp
	GameManager.player_life_changed.emit(hp)
	
	hit_material = StandardMaterial3D.new()
	hit_material.albedo_color = Color.WHITE
	hit_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func _physics_process(delta: float) -> void:
	var dir2D: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	
	if joystick and joystick.touch_index != -1:
		dir2D = joystick.direction
		
	var dir3D: Vector3 = Vector3(dir2D.x, 0.0, dir2D.y)
	
	velocity = dir3D * speed + knockback
	knockback = knockback.move_toward(Vector3.ZERO, knockback_friction * delta)
	move_and_slide()
	
	var is_moving: bool = dir3D.length() > 0.01
	
	if is_moving:
		var target_angle: float = atan2(dir3D.x, dir3D.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_angle, rotation_speed * delta)
		
	if anim_tree:
		anim_tree.set("parameters/conditions/idle", not is_moving)
		anim_tree.set("parameters/conditions/running", is_moving)

func take_damage(amount: int, source_position: Vector3) -> void:
	hp -= amount
	GameManager.player_life_changed.emit(hp)
	
	if hurt_sound:
		hurt_sound.play()
		
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam and cam.has_method("add_trauma"):
		cam.add_trauma(0.6)
	_trigger_hitstop(0.06)
	
	var push_dir: Vector3 = global_position - source_position
	push_dir.y = 0.0
	knockback = push_dir.normalized() * knockback_force
	
	if mesh:
		mesh.material_overlay = hit_material
		await get_tree().create_timer(0.1).timeout
		if is_instance_valid(mesh):
			mesh.material_overlay = null
			
	if hp <= 0:
		GameManager.restart.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event
		if touch.pressed:
			_cast_attack_ray(touch.position)

func _cast_attack_ray(screen_pos: Vector2) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera or not attack_vfx_scene:
		return
		
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var end: Vector3 = origin + camera.project_ray_normal(screen_pos) * 100.0
	
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, end, 1 + 4)
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	
	if not result.is_empty():
		var hit_pos: Vector3 = result["position"]
		var collider: Object = result["collider"]
		
		if collider is Enemy:
			hit_pos = collider.global_position
			
		var vfx: Node3D = attack_vfx_scene.instantiate()
		get_parent().add_child(vfx)
		vfx.global_position = hit_pos

func _trigger_hitstop(duration: float = 0.05) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
