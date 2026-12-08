extends CharacterBody3D
class_name Enemy

@export var speed: float = 4.0
@export var damage: int = 1
@export var max_hp: int = 1
@export var spawn_fx_scene: PackedScene
@export var orb_scene: PackedScene = preload("res://Scenes/orb.tscn")
@export var blood_splat_scene: PackedScene = preload("res://Scenes/blood_splat.tscn")

@onready var hitbox: Area3D = $Hitbox
@onready var model: Node3D = $Model
@onready var anim_player: AnimationPlayer = find_child("AnimationPlayer")

var hp: int
var is_spawning: bool = true
var is_dead: bool = false

func _ready() -> void:
	hp = max_hp
	hitbox.body_entered.connect(_on_hitbox_body_entered)
	
	if anim_player:
		for anim_name: String in anim_player.get_animation_list():
			if "run" in anim_name.to_lower() or "sprint" in anim_name.to_lower() or "walk" in anim_name.to_lower():
				anim_player.play(anim_name)
				break

			
	if spawn_fx_scene:
		var fx: Node3D = spawn_fx_scene.instantiate()
		get_parent().add_child(fx)
		fx.global_position = global_position
		
	model.scale.y = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(model, "scale:y", 1.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: is_spawning = false)

func _physics_process(delta: float) -> void:
	if is_spawning or is_dead:
		return
		
	var player: Node3D = get_tree().get_first_node_in_group("player")
	if player:
		var direction: Vector3 = player.global_position - global_position
		direction.y = 0.0
		direction = direction.normalized()
		
		if direction.length() > 0.01:
			model.rotation.y = atan2(direction.x, direction.z)
			
		velocity = direction * speed
		move_and_slide()

func take_damage(amount: int) -> void:
	if is_dead:
		return
	hp -= amount
	if hp <= 0:
		die()

func die() -> void:
	is_dead = true
	collision_layer = 0
	hitbox.set_deferred("monitoring", false)
	
	if anim_player:
		anim_player.stop()
		
	# Screen shake + Hitstop
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam and cam.has_method("add_trauma"):
		cam.add_trauma(0.35)
	_trigger_hitstop(0.04)
	
	# Tache de sang au sol avec rotation et taille aléatoires
	if blood_splat_scene:
		var splat: Node3D = blood_splat_scene.instantiate()
		splat.position = Vector3(global_position.x, 0.02, global_position.z)
		splat.rotation.y = randf_range(0.0, TAU)
		splat.scale = Vector3.ONE * randf_range(0.8, 1.4)
		get_parent().add_child.call_deferred(splat)
		
	# Apparition de l'orbe
	if orb_scene:
		var orb: Node3D = orb_scene.instantiate()
		orb.position = global_position + Vector3(0.0, 0.5, 0.0)
		get_parent().add_child.call_deferred(orb)

	var tween: Tween = create_tween()
	tween.tween_property(model, "rotation:x", -PI / 2.0, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "position:y", -1.0, 0.5)
	tween.tween_callback(queue_free)


func _trigger_hitstop(duration: float = 0.04) -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0

func _on_hitbox_body_entered(body: Node3D) -> void:
	if is_dead:
		return
	if body is Player:
		body.take_damage(damage, global_position)
		queue_free()
