class_name RobotVisual
extends Node3D


enum Face {
	ANGRY,
	DEATH,
	HAPPY,
	HIT
}


@export_category("Blend Speeds")
@export var movement_blend_speed: float = 6.0
@export var shoot_blend_speed: float = 8.0

@export_category("Face")
@export var hit_face_duration: float = 0.15
@export var face_emission_energy: float = 4.0

@export_subgroup("Emission Colours")
@export_color_no_alpha var friendly_emission_color: Color = Color(
	0.2,
	0.8,
	1.0
)

@export_color_no_alpha var hostile_emission_color: Color = Color(
	1.0,
	0.025,
	0.01
)

@export_color_no_alpha var hit_emission_color: Color = Color(
	1.0,
	0.65,
	0.1
)

@export_color_no_alpha var death_emission_color: Color = Color(
	0.08,
	0.08,
	0.1
)

@onready var robot: Robot = get_parent() as Robot
@onready var animation_tree: AnimationTree = $AnimationTree
@onready var face_mesh: MeshInstance3D = %FaceMesh

var face_textures: Array[Texture2D] = [
	preload("uid://j88qjpyloiam"),
	preload("uid://x2fjikotv7is"),
	preload("uid://claa8l0fsyaew"),
	preload("uid://kqw8dodig5ku")
]

var movement_blend: float = 0.0
var shoot_blend: float = 0.0

var face_material: BaseMaterial3D
var hit_face_timer: float = 0.0
var previous_health: float
var previous_corruption: float = 0.0


func _ready() -> void:
	animation_tree.active = true

	animation_tree.set(
		"parameters/MovementBlend/blend_amount",
		movement_blend
	)

	animation_tree.set(
		"parameters/ShootBlend/blend_amount",
		shoot_blend
	)

	_prepare_face_material()

	if not is_instance_valid(robot):
		return

	previous_health = robot.maximum_health
	previous_corruption = robot.cleansing_progress

	robot.allegiance_changed.connect(
		_on_robot_allegiance_changed
	)

	robot.health_changed.connect(
		_on_robot_health_changed
	)

	robot.corruption_changed.connect(
		_on_robot_corruption_changed
	)

	await get_tree().process_frame

	_apply_allegiance_face()


func _process(delta: float) -> void:
	if not is_instance_valid(robot):
		return

	_update_movement_blend(delta)
	_update_shoot_blend(delta)
	_update_hit_face(delta)


func _prepare_face_material() -> void:
	var active_material := face_mesh.get_active_material(0)

	if active_material is not BaseMaterial3D:
		push_error(
			"FaceMesh must use a StandardMaterial3D."
		)
		return

	face_material = active_material.duplicate(
		true
	) as BaseMaterial3D

	face_mesh.set_surface_override_material(
		0,
		face_material
	)


func _set_face(face: Face) -> void:
	if not is_instance_valid(face_material):
		return

	face_material.albedo_texture = face_textures[face]
	face_material.emission_enabled = true
	face_material.emission_texture = face_textures[face]
	face_material.emission = _get_face_emission_color(face)
	face_material.emission_energy_multiplier = (
		face_emission_energy
	)

func _get_face_emission_color(face: Face) -> Color:
	match face:
		Face.HAPPY:
			return friendly_emission_color

		Face.ANGRY:
			return hostile_emission_color

		Face.HIT:
			return hit_emission_color

		Face.DEATH:
			return death_emission_color

	return Color.WHITE

func _apply_allegiance_face() -> void:
	if not is_instance_valid(robot):
		return

	if hit_face_timer > 0.0:
		return

	match robot.allegiance:
		Robot.Allegiance.COMPANION:
			_set_face(Face.HAPPY)

		Robot.Allegiance.HOSTILE:
			_set_face(Face.ANGRY)


func _show_hit_face() -> void:
	hit_face_timer = hit_face_duration
	_set_face(Face.HIT)


func _update_hit_face(delta: float) -> void:
	if hit_face_timer <= 0.0:
		return

	hit_face_timer = maxf(
		hit_face_timer - delta,
		0.0
	)

	if hit_face_timer <= 0.0:
		_apply_allegiance_face()


func _on_robot_allegiance_changed(
	_new_allegiance: Robot.Allegiance
) -> void:
	_apply_allegiance_face()


func _on_robot_health_changed(
	current: float,
	_maximum: float
) -> void:
	if current < previous_health:
		_show_hit_face()

	previous_health = current


func _on_robot_corruption_changed(
	current: float,
	_required: float
) -> void:
	if current > previous_corruption:
		_show_hit_face()

	previous_corruption = current


func _update_movement_blend(delta: float) -> void:
	var horizontal_velocity := Vector2(
		robot.velocity.x,
		robot.velocity.z
	)

	var horizontal_speed := horizontal_velocity.length()

	var target_blend := clampf(
		horizontal_speed / robot.move_speed,
		0.0,
		1.0
	)

	movement_blend = move_toward(
		movement_blend,
		target_blend,
		movement_blend_speed * delta
	)

	animation_tree.set(
		"parameters/MovementBlend/blend_amount",
		movement_blend
	)


func _update_shoot_blend(delta: float) -> void:
	var is_combat_ready := (
		robot.current_state == Robot.State.CHASING
		or robot.current_state == Robot.State.ATTACKING
	)

	var target_blend := (
		1.0 if is_combat_ready else 0.0
	)

	shoot_blend = move_toward(
		shoot_blend,
		target_blend,
		shoot_blend_speed * delta
	)

	animation_tree.set(
		"parameters/ShootBlend/blend_amount",
		shoot_blend
	)