class_name RobotProjectileHit
extends Node3D


@export var effect_duration: float = 0.5

@onready var flash_core: MeshInstance3D = $FlashCore
@onready var burst_particles: GPUParticles3D = $BurstParticles
@onready var glow_light: OmniLight3D = $GlowLight


func _ready() -> void:
	burst_particles.restart()
	burst_particles.emitting = true

	flash_core.scale = Vector3.ONE * 0.15
	flash_core.transparency = 0.0

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		flash_core,
		"scale",
		Vector3.ONE * 1.5,
		0.18
	).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_OUT
	)

	tween.tween_property(
		flash_core,
		"transparency",
		1.0,
		0.2
	).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_IN
	)

	tween.tween_property(
		glow_light,
		"light_energy",
		0.0,
		0.25
	).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_OUT
	)

	await get_tree().create_timer(
		effect_duration
	).timeout

	queue_free()