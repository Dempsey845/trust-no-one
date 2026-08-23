class_name HitscanTracer
extends Node3D


@export var duration: float = 0.15
@export var minimum_length: float = 0.05

@onready var tracer_mesh: MeshInstance3D = $TracerMesh


func setup(
	start_position: Vector3,
	end_position: Vector3
) -> void:
	var direction := end_position - start_position
	var length := direction.length()

	if length <= minimum_length:
		queue_free()
		return

	global_position = (
		start_position + end_position
	) * 0.5

	look_at(
		end_position,
		Vector3.UP
	)

	tracer_mesh.scale.z = length

	var tween := create_tween()

	tween.tween_property(
		tracer_mesh,
		"transparency",
		1.0,
		duration
	)

	tween.tween_callback(queue_free)