# Fourni : une tache de sang au sol, qui prend une texture au hasard parmi `textures`.
# À vous (juice 1.3) : la faire disparaître en fondu après quelques secondes.
extends Node3D

@export var textures: Array[Texture2D] = []
@export var stay_duration: float = 5.0
@export var fade_duration: float = 1.0

@onready var mesh: MeshInstance3D = $Mesh

func _ready() -> void:
	var material: StandardMaterial3D = mesh.material_override.duplicate()
	if not textures.is_empty():
		material.albedo_texture = textures.pick_random()
	mesh.material_override = material
	mesh.position.y = randf_range(0.015, 0.03)
	
	var tween: Tween = create_tween()
	tween.tween_interval(stay_duration)
	tween.tween_property(material, "albedo_color:a", 0.0, fade_duration)
	tween.tween_callback(queue_free)
