extends Node

@export var wave_manager: WaveManager
@export var companion_scene: PackedScene
@export var player: Player
@export var companion_container: Node3D
@export var companion_spawn_points: Array[Marker3D]

func _ready() -> void:
	wave_manager.wave_completed.connect(_on_wave_completed)

func _update_companion_values(companion: Robot):
	var difficulty: float = wave_manager._get_current_difficulty()

	companion.set(
		"projectile_speed",
		lerpf(
			wave_manager.projectile_speed,
			wave_manager.max_projectile_speed,
			difficulty
		)
	)

	companion.set(
		"attack_damage",
		lerpf(
			wave_manager.attack_damage,
			wave_manager.max_attack_damage,
			difficulty
		)
	)

	companion.set(
		"attacks_per_second",
		lerpf(
			wave_manager.attacks_per_second,
			wave_manager.max_attacks_per_second,
			difficulty
		)
	)

	companion.set(
		"maximum_health",
		lerpf(
			wave_manager.maximum_health,
			wave_manager.max_maximum_health,
			difficulty
		)
	)


func _spawn_new_companion() -> void:
	var companion: Robot = companion_scene.instantiate() as Node3D

	companion.player = player
	companion.starting_allegiance = Robot.Allegiance.COMPANION

	_update_companion_values(companion)
	
	companion_container.add_child(companion)

	var spawn_point: Marker3D = companion_spawn_points.pick_random()

	companion.global_transform = spawn_point.global_transform

func _on_wave_completed(wave_number: int):
	if wave_number % 5 == 0:
		for companion: Robot in companion_container.get_children():
			_update_companion_values(companion)
		_spawn_new_companion()