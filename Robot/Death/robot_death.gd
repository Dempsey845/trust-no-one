extends Node3D

@export var base_mesh: MeshInstance3D

func _ready() -> void:
	await get_tree().create_timer(1.0).timeout
	dissolve()

func dissolve() -> void:
	var tween: Tween = create_tween()

	tween.tween_method(
		func(value: float) -> void:
			base_mesh.set_instance_shader_parameter(
				"dissolve_progress",
				value
			),
		0.0,
		1.0,
		2.0
	)

	await tween.finished
	queue_free()
