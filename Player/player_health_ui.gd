class_name PlayerHealthUI
extends Control


@export var update_duration: float = 0.25
@export var damage_flash_duration: float = 0.18

@onready var health_bar: ProgressBar = %HealthBar
@onready var health_value: Label = %HealthValue
@onready var damage_flash: Panel = %DamageFlash

var health_tween: Tween
var previous_health: float = 100.0


func _ready() -> void:
	damage_flash.modulate.a = 0.0

	set_health(
		health_bar.value,
		health_bar.max_value,
		false
	)


func set_health(
	current: float,
	maximum: float,
	animate: bool = true
) -> void:
	current = clampf(
		current,
		0.0,
		maximum
	)

	var took_damage := current < previous_health
	previous_health = current

	health_bar.max_value = maximum

	health_value.text = "%d / %d" % [
		roundi(current),
		roundi(maximum)
	]

	if is_instance_valid(health_tween):
		health_tween.kill()

	if animate:
		health_tween = create_tween()

		health_tween.tween_property(
			health_bar,
			"value",
			current,
			update_duration
		).set_trans(
			Tween.TRANS_QUAD
		).set_ease(
			Tween.EASE_OUT
		)
	else:
		health_bar.value = current

	if took_damage:
		_play_damage_flash()


func _play_damage_flash() -> void:
	damage_flash.modulate.a = 0.55

	var flash_tween := create_tween()

	flash_tween.tween_property(
		damage_flash,
		"modulate:a",
		0.0,
		damage_flash_duration
	)
