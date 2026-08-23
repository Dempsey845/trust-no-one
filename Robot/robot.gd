extends CharacterBody3D

@export var corruption: float = 3.0
@export var is_corrupted: bool = true


func take_hit(amount: float) -> void:
	if not is_corrupted:
		_on_innocent_robot_shot()
		return

	corruption -= amount

	if corruption <= 0.0:
		_cleanse_robot()


func _cleanse_robot() -> void:
	is_corrupted = false
	print("Robot cleansed")


func _on_innocent_robot_shot() -> void:
	print("Innocent robot was shot")