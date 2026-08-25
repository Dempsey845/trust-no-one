class_name WaveUI
extends Control


@export var wave_manager: WaveManager
@export var value_update_duration: float = 0.2

@onready var wave_panel: Panel = %WavePanel
@onready var wave_number: Label = %WaveNumber
@onready var status_label: Label = %StatusLabel
@onready var enemy_count: Label = %EnemyCount
@onready var enemy_bar: ProgressBar = %EnemyBar

var enemy_tween: Tween
var current_enemy_total: int = 0


func _ready() -> void:
	if not is_instance_valid(wave_manager):
		push_error(
			"WaveUI has no WaveManager assigned."
		)
		return

	wave_manager.wave_started.connect(
		_on_wave_started
	)

	wave_manager.enemy_count_changed.connect(
		_on_enemy_count_changed
	)

	wave_manager.wave_completed.connect(
		_on_wave_completed
	)

	wave_manager.all_waves_completed.connect(
		_on_all_waves_completed
	)


func _on_wave_started(
	new_wave_number: int,
	total_enemies: int
) -> void:
	current_enemy_total = total_enemies

	wave_number.text = "%02d" % new_wave_number
	status_label.text = "HOSTILES DETECTED"

	status_label.add_theme_color_override(
		"font_color",
		Color(0.12, 0.72, 1.0)
	)

	enemy_bar.max_value = total_enemies
	enemy_bar.value = total_enemies

	_update_enemy_text(
		total_enemies
	)

	_play_wave_start_animation()


func _on_enemy_count_changed(
	remaining_enemies: int,
	total_enemies: int
) -> void:
	current_enemy_total = total_enemies

	_update_enemy_text(
		remaining_enemies
	)

	if is_instance_valid(enemy_tween):
		enemy_tween.kill()

	enemy_tween = create_tween()

	enemy_tween.tween_property(
		enemy_bar,
		"value",
		remaining_enemies,
		value_update_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)


func _on_wave_completed(
	_completed_wave: int
) -> void:
	status_label.text = "WAVE CLEARED"

	status_label.add_theme_color_override(
		"font_color",
		Color(0.25, 1.0, 0.75)
	)

	_update_enemy_text(0)


func _on_all_waves_completed() -> void:
	status_label.text = "ARENA CLEARED"

	status_label.add_theme_color_override(
		"font_color",
		Color(0.55, 1.0, 0.85)
	)

	enemy_count.text = "COMPLETE"
	enemy_bar.value = 0.0


func _update_enemy_text(
	remaining_enemies: int
) -> void:
	enemy_count.text = "%d / %d" % [
		remaining_enemies,
		current_enemy_total
	]


func _play_wave_start_animation() -> void:
	wave_panel.modulate.a = 0.0
	wave_panel.position.y -= 20.0

	var target_position := wave_panel.position

	target_position.y += 20.0

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		wave_panel,
		"modulate:a",
		1.0,
		0.25
	)

	tween.tween_property(
		wave_panel,
		"position",
		target_position,
		0.3
	).set_trans(
		Tween.TRANS_BACK
	).set_ease(
		Tween.EASE_OUT
	)
