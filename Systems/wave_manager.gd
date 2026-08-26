class_name WaveManager
extends Node

signal wave_started(wave_number: int, enemy_count: int)
signal wave_completed(wave_number: int)
signal all_waves_completed

signal enemy_count_changed(remaining_enemies: int,total_enemies: int)

enum EnemyType {
	ROBOT
}

@export_category("Wave Setup")
@export var player: Player
@export var enemy_container: Node3D
@export var enemy_spawn_points: Array[Marker3D]
@export var difficulty_curve: Curve
@export var maximum_waves: int = 10
@export var starting_enemy_count: int = 3
@export var additional_enemies_per_wave: int = 1
@export var upgrade_manager: UpgradeManager

@export var time_between_waves: float = 2.0
@export var start_automatically: bool = true

@export_category("Starting Difficulty")
@export var projectile_speed: float = 18.0
@export var attack_damage: float = 4.0
@export var attacks_per_second: float = 1.5
@export var maximum_health: float = 50.0

@export_category("Maximum Difficulty")
@export var max_projectile_speed: float = 30.0
@export var max_attack_damage: float = 12.0
@export var max_attacks_per_second: float = 3.0
@export var max_maximum_health: float = 150.0

@onready var wave_complete_player: AudioStreamPlayer = $WaveCompletePlayer

var enemy_scenes: Dictionary[EnemyType, PackedScene] = {
	EnemyType.ROBOT: preload("uid://o1dedc0gr8j2")
}

var current_wave: int = 0
var living_enemy_count: int = 0
var wave_in_progress: bool = false
var waves_finished: bool = false
var current_wave_enemy_total: int = 0

func _ready() -> void:
	if not start_automatically:
		return

	call_deferred("start_next_wave")

	enemy_spawn_points.shuffle()


func start_next_wave() -> void:
	if wave_in_progress or waves_finished:
		return

	if player.player_health.is_dead:
		return

	if current_wave >= maximum_waves:
		_finish_all_waves()
		return

	if not _can_spawn_enemies():
		return

	current_wave += 1
	wave_in_progress = true

	var enemy_count := _get_enemy_count_for_wave(current_wave)

	current_wave_enemy_total = enemy_count
	living_enemy_count = enemy_count

	wave_started.emit(
		current_wave,
		enemy_count
	)

	enemy_count_changed.emit(
		living_enemy_count,
		current_wave_enemy_total
	)

	for enemy_index in enemy_count:
		_spawn_enemy(
			EnemyType.ROBOT,
			enemy_index
		)


func _spawn_enemy(
	enemy_type: EnemyType,
	enemy_index: int
) -> void:
	var enemy_scene: PackedScene = enemy_scenes.get(enemy_type)

	if enemy_scene == null:
		push_error("No scene configured for enemy type: %s" % enemy_type)
		_register_failed_spawn()
		return

	var enemy := enemy_scene.instantiate() as Node3D

	if enemy == null:
		push_error("Enemy scene root must inherit from Node3D.")
		_register_failed_spawn()
		return

	enemy.player = player

	var difficulty := _get_current_difficulty()

	enemy.set(
		"projectile_speed",
		lerpf(
			projectile_speed,
			max_projectile_speed,
			difficulty
		)
	)

	enemy.set(
		"attack_damage",
		lerpf(
			attack_damage,
			max_attack_damage,
			difficulty
		)
	)

	enemy.set(
		"attacks_per_second",
		lerpf(
			attacks_per_second,
			max_attacks_per_second,
			difficulty
		)
	)

	enemy.set(
		"maximum_health",
		lerpf(
			maximum_health,
			max_maximum_health,
			difficulty
		)
	)

	enemy.tree_exited.connect(
		_on_enemy_removed,
		CONNECT_ONE_SHOT
	)

	enemy_container.add_child(enemy)

	var spawn_point := enemy_spawn_points[
		enemy_index
	]

	enemy.global_transform = spawn_point.global_transform


func _on_enemy_removed() -> void:
	if not wave_in_progress:
		return

	living_enemy_count = maxi(
		living_enemy_count - 1,
		0
	)

	enemy_count_changed.emit(
		living_enemy_count,
		current_wave_enemy_total
	)

	if living_enemy_count > 0:
		return

	if is_inside_tree():
		_complete_current_wave()


func _register_failed_spawn() -> void:
	living_enemy_count = maxi(
		living_enemy_count - 1,
		0
	)

	enemy_count_changed.emit(
		living_enemy_count,
		current_wave_enemy_total
	)

	if living_enemy_count == 0:
		_complete_current_wave()


func _complete_current_wave() -> void:
	if not wave_in_progress:
		return

	wave_in_progress = false
	wave_complete_player.play()
	wave_completed.emit(current_wave)

	if current_wave >= maximum_waves:
		_finish_all_waves()
		return

	await get_tree().create_timer(
		time_between_waves
	).timeout

	upgrade_manager.offer_upgrade_selection(current_wave)

	await upgrade_manager.selection_finished

	await get_tree().create_timer(
		time_between_waves
	).timeout

	start_next_wave()


func _finish_all_waves() -> void:
	if waves_finished:
		return

	waves_finished = true
	wave_in_progress = false
	all_waves_completed.emit()


func _get_enemy_count_for_wave(
	wave_number: int
) -> int:
	var requested_enemy_count := (
		starting_enemy_count
		+ (
			(wave_number - 1)
			* additional_enemies_per_wave
		)
	)

	return mini(
		requested_enemy_count,
		enemy_spawn_points.size()
	)


func _get_current_difficulty() -> float:
	var wave_progress := 1.0

	if maximum_waves > 1:
		wave_progress = float(current_wave - 1) / float(
			maximum_waves - 1
		)

	var difficulty := wave_progress

	if difficulty_curve != null:
		difficulty = difficulty_curve.sample_baked(
			wave_progress
		)

	return clampf(difficulty, 0.0, 1.0)


func _can_spawn_enemies() -> bool:
	if not is_instance_valid(enemy_container):
		push_error("WaveManager has no enemy container.")
		return false

	if enemy_spawn_points.is_empty():
		push_error("WaveManager has no enemy spawn points.")
		return false

	return true
