class_name PlayerHealth
extends Node


signal health_changed(current: float, maximum: float)
signal damage_taken(amount: float, current_health: float)
signal health_restored(amount: float, current_health: float)
signal death


@export_category("Health")
@export var maximum_health: float = 100.0
@export var start_with_full_health: bool = true

@export_category("Damage")
@export var invulnerability_duration: float = 0.15

@export_category("References")
@export var health_ui: PlayerHealthUI

var current_health: float
var invulnerability_timer: float = 0.0
var is_dead: bool = false


func _ready() -> void:
	if start_with_full_health:
		current_health = maximum_health
	else:
		current_health = 1.0

	if is_instance_valid(health_ui):
		await get_tree().process_frame

		health_ui.set_health(
			current_health,
			maximum_health,
			false
		)

	health_changed.emit(
		current_health,
		maximum_health
	)


func _process(delta: float) -> void:
	invulnerability_timer = maxf(
		invulnerability_timer - delta,
		0.0
	)


func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return

	if is_dead:
		return

	if invulnerability_timer > 0.0:
		return

	var previous_health := current_health

	current_health = maxf(
		current_health - amount,
		0.0
	)

	var actual_damage := (
		previous_health - current_health
	)

	if actual_damage <= 0.0:
		return

	invulnerability_timer = invulnerability_duration

	damage_taken.emit(
		actual_damage,
		current_health
	)

	_update_health()

	if current_health <= 0.0:
		_die()


func restore_health(amount: float) -> void:
	if amount <= 0.0:
		return

	if is_dead:
		return

	var previous_health := current_health

	current_health = minf(
		current_health + amount,
		maximum_health
	)

	var restored_amount := (
		current_health - previous_health
	)

	if restored_amount <= 0.0:
		return

	health_restored.emit(
		restored_amount,
		current_health
	)

	_update_health()


func restore_completely() -> void:
	restore_health(
		maximum_health - current_health
	)


func increase_maximum_health(
	amount: float,
	restore_added_health: bool = true
) -> void:
	if amount <= 0.0:
		return

	maximum_health += amount

	if restore_added_health:
		current_health += amount

	current_health = minf(
		current_health,
		maximum_health
	)

	_update_health()


func reset_health() -> void:
	is_dead = false
	invulnerability_timer = 0.0
	current_health = maximum_health

	_update_health(false)


func _update_health(
	animate: bool = true
) -> void:
	health_changed.emit(
		current_health,
		maximum_health
	)

	if is_instance_valid(health_ui):
		health_ui.set_health(
			current_health,
			maximum_health,
			animate
		)


func _die() -> void:
	if is_dead:
		return

	is_dead = true
	death.emit()


func get_health_percentage() -> float:
	if maximum_health <= 0.0:
		return 0.0

	return current_health / maximum_health


func can_take_damage() -> bool:
	return (
		not is_dead
		and invulnerability_timer <= 0.0
	)