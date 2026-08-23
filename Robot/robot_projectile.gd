class_name RobotProjectile
extends Area3D


@export var default_speed: float = 18.0
@export var default_lifetime: float = 4.0

var direction: Vector3 = Vector3.FORWARD
var speed: float
var damage: float
var remaining_lifetime: float
var source_robot: Robot
var hostile_projectile: bool = true
var has_hit: bool = false

var projectile_hit_scene: PackedScene = preload("uid://ba86idjmg3t1x")


func _ready() -> void:
	speed = default_speed
	remaining_lifetime = default_lifetime
	body_entered.connect(_on_body_entered)


func setup(
	travel_direction: Vector3,
	new_damage: float,
	new_speed: float,
	new_lifetime: float,
	new_source: Robot,
	is_hostile: bool
) -> void:
	direction = travel_direction.normalized()
	damage = new_damage
	speed = new_speed
	remaining_lifetime = new_lifetime
	source_robot = new_source
	hostile_projectile = is_hostile

	if direction.length_squared() > 0.001:
		look_at(
			global_position + direction,
			Vector3.UP
		)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta

	remaining_lifetime -= delta

	if remaining_lifetime <= 0.0:
		queue_free()


func _create_hit_effect() -> void:
	if not is_instance_valid(projectile_hit_scene):
		return

	var hit_effect := projectile_hit_scene.instantiate()

	if hit_effect is not Node3D:
		hit_effect.queue_free()
		return

	get_tree().current_scene.add_child(hit_effect)
	hit_effect.global_position = global_position

func _on_body_entered(body: Node3D) -> void:
	if has_hit:
		return

	if body == source_robot:
		return

	if hostile_projectile:
		if not _is_valid_hostile_target(body):
			return

		if body.has_method("take_damage"):
			has_hit = true
			body.take_damage(damage)
			_create_hit_effect()
			queue_free()
	else:
		if not body.is_in_group("hostile_robots"):
			return

		if body.has_method("take_hit"):
			has_hit = true
			body.take_hit(damage)
			_create_hit_effect()
			queue_free()


func _is_valid_hostile_target(body: Node3D) -> bool:
	if body.is_in_group("robot_companions"):
		return true

	if is_instance_valid(source_robot):
		if body == source_robot.player:
			return true

	return false
