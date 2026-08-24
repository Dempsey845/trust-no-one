extends Node3D

@onready var robot: Robot = get_parent()
@onready var electricity: GPUParticles3D = $Electricity
@onready var flash_light: OmniLight3D = $FlashLight

func _ready() -> void:
	if robot.starting_allegiance == Robot.Allegiance.HOSTILE:
		queue_free()
	
	robot.corrupted.connect(_on_robot_corrupted)

func _on_robot_corrupted():
	play_corrupted_effect()

func play_corrupted_effect() -> void:
	electricity.restart()
	electricity.emitting = true

	flash_light.visible = true
	flash_light.light_energy = 2.5

	var tween := create_tween()
	tween.tween_property(
		flash_light,
		"light_energy",
		0.0,
		0.2
	)
	tween.tween_callback(
		flash_light.hide
	)