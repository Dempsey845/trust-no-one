class_name Player
extends CharacterBody3D

@export_category("Death")
@export var death_label: Label

@export_category("Movement")
@export var move_speed: float = 7.0
@export var ground_acceleration: float = 35.0
@export var ground_deceleration: float = 30.0
@export var air_acceleration: float = 10.0

@export_category("Jump")
@export var jump_velocity: float = 7.0
@export var gravity: float = 22.0
@export var fall_gravity_multiplier: float = 1.4
@export var jump_cut_multiplier: float = 2.5

@export_category("Camera")
@export var mouse_sensitivity: float = 0.0025
@export var controller_look_sensitivity: float = 2.5
@export var minimum_pitch: float = -85.0
@export var maximum_pitch: float = 85.0

@export_category("Shooting")
@export var shot_damage: float = 10.0
@export var shots_per_second: float = 4.0
@export var tracer_scene: PackedScene
@export var hit_scene: PackedScene
@onready var shoot_player: AudioStreamPlayer = $SoundEffects/ShootPlayer

@export_category("Surge")
@export var surge_damage: float = 100.0

@export_category("Recoil")
@export var recoil_x_rot: float = -5.0
@export var recoil_z_pos: float = 0.05
@export var recoil_x_rot_ads: float = -2.0
@export var recoil_z_pos_ads: float = 0.02

@export_range(0.05, 0.5) var recoil_kick_fraction: float = 0.2
@export var arm_rig: ArmRig

@export_category("ADS")
@export var normal_fov: float = 75.0
@export var ads_fov: float = 60.0
@export var ads_fov_transition_duration: float = 0.2

@export_category("Arm Sway")
@export var sway_rotation_amount: float = 1.5
@export var sway_roll_amount: float = 0.75
@export var sway_position_amount: float = 0.035
@export var sway_follow_speed: float = 12.0
@export var sway_return_speed: float = 8.0
@export var maximum_sway_rotation: float = 6.0
@export var maximum_sway_position: float = 0.08

@export_category("Movement Bob")
@export var bob_frequency: float = 1.8
@export var bob_vertical_amount: float = 0.035
@export var bob_horizontal_amount: float = 0.025
@export var bob_rotation_amount: float = 0.8
@export var bob_transition_speed: float = 8.0

@export_category("Idle Breathing")
@export var breathing_frequency: float = 0.25
@export var breathing_vertical_amount: float = 0.012
@export var breathing_horizontal_amount: float = 0.004
@export var breathing_rotation_amount: float = 0.25

@onready var head: Node3D = %Head
@onready var camera: Camera3D = %Camera3D
@onready var arms: Node3D = %Arms
@onready var arm_animation_player: AnimationPlayer = %ArmAnimationPlayer
@onready var shoot_ray_cast: RayCast3D = %ShootRayCast
@onready var rifle_muzzle: Marker3D = %RifleMuzzle
@onready var ads_animation_player: AnimationPlayer = $Head/Camera3D/ADS/ADS_AnimationPlayer
@onready var player_health: PlayerHealth = %PlayerHealth
@onready var camera_animation_player: AnimationPlayer = $Head/Camera3D/CameraAnimationPlayer
@onready var surge_ray_cast: RayCast3D = %SurgeRayCast
@onready var surge_area: Area3D = $SurgeArea
@onready var surge_icon: TextureRect = $CanvasLayer/SurgeIcon
@onready var surge_player: AudioStreamPlayer = $SoundEffects/SurgePlayer

var camera_pitch: float = 0.0
var shot_cooldown: float = 0.0

var arms_start_position: Vector3
var arms_start_rotation: Vector3

var arm_sway_rotation_target: Vector3 = Vector3.ZERO
var arm_sway_position_target: Vector3 = Vector3.ZERO

var bob_time: float = 0.0
var breathing_time: float = 0.0
var bob_weight: float = 0.0

var is_aiming: bool = false

var arm_rig_start_position: Vector3
var arm_rig_start_rotation: Vector3

var recoil_tween: Tween
var recoil_weight: float = 0.0
var active_recoil_rotation: float = 0.0
var active_recoil_position: float = 0.0

var fov_tween: Tween

var can_surge: bool = true
var unlocked_surge_attack: bool = false
var surge_targets: Array[Robot]

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	arms_start_position = arms.position
	arms_start_rotation = arms.rotation

	arm_rig_start_position = arm_rig.position
	arm_rig_start_rotation = arm_rig.rotation

	camera.fov = normal_fov

	player_health.death.connect(func():
		velocity.z = 0.0
		velocity.x = 0.0
		camera_animation_player.play("death")
		death_label.visible = true
	)

	arm_rig.surge_complete.connect(func():
		for surge_target: Robot in surge_targets:
			if is_instance_valid(surge_target):
				if is_instance_valid(surge_target.surge_particles):
					surge_target.surge_particles.reparent(get_tree().current_scene)
					surge_target.surge_particles.play(true)
				surge_target.take_hit(surge_damage)
				await get_tree().create_timer(0.1).timeout
		
		can_surge = true
		surge_targets.clear()
	)


func _unhandled_input(event: InputEvent) -> void:
	if !player_health.is_dead:
		_handle_ads_input(event)

		if event is InputEventMouseMotion:
			_rotate_camera(
				event.relative.x * mouse_sensitivity,
				event.relative.y * mouse_sensitivity
			)
	else:
		if event.is_action_pressed("retry"):
			get_tree().reload_current_scene()

	if event.is_action_pressed("pause"):
		_toggle_mouse_capture()


func _get_overlapping_surge_targets():
	var overlapping_bodies = surge_area.get_overlapping_bodies()
	for body in overlapping_bodies:
		if body is not Robot:
			continue
		
		var robot: Robot = body

		if robot.allegiance != Robot.Allegiance.HOSTILE:
			continue
		
		surge_targets.append(robot)

func _update_surge_attack():
	var collider = surge_ray_cast.get_collider()
	if collider is Robot and collider.allegiance == Robot.Allegiance.HOSTILE:
		surge_icon.visible = true
		surge_area.global_position = surge_ray_cast.get_collision_point()

		if Input.is_action_just_pressed("surge"):
			_get_overlapping_surge_targets()
			arm_rig.play_surge()
			can_surge = false
			surge_player.play()

func _process(_delta: float) -> void:
	if unlocked_surge_attack and can_surge and surge_ray_cast.is_colliding():
		_update_surge_attack()
	else:
		surge_icon.visible = false



func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	if !player_health.is_dead:
		_update_arm_sway(delta)
		_apply_controller_look(delta)
		_handle_jump()
		_handle_movement(delta)
		_handle_shooting(delta)

	move_and_slide()

func take_damage(amount: float) -> void:
	player_health.take_damage(amount)

func _handle_movement(delta: float) -> void:
	var input_direction: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)

	var local_direction: Vector3 = Vector3(
		input_direction.x,
		0.0,
		input_direction.y
	)

	var move_direction: Vector3 = (
		global_basis * local_direction
	).normalized()

	var target_velocity: Vector3 = move_direction * move_speed

	var acceleration: float

	if not is_on_floor():
		acceleration = air_acceleration
	elif move_direction.length_squared() > 0.0:
		acceleration = ground_acceleration
	else:
		acceleration = ground_deceleration

	velocity.x = move_toward(
		velocity.x,
		target_velocity.x,
		acceleration * delta
	)

	velocity.z = move_toward(
		velocity.z,
		target_velocity.z,
		acceleration * delta
	)


func _handle_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	if (
		Input.is_action_just_released("jump")
		and velocity.y > 0.0
	):
		velocity.y /= jump_cut_multiplier


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -0.5

		return

	var current_gravity: float = gravity

	if velocity.y < 0.0:
		current_gravity *= fall_gravity_multiplier

	velocity.y -= current_gravity * delta


func _apply_controller_look(delta: float) -> void:
	var look_input: Vector2 = Input.get_vector(
		"look_left",
		"look_right",
		"look_up",
		"look_down"
	)

	if look_input.length_squared() <= 0.0:
		return

	_rotate_camera(
		look_input.x * controller_look_sensitivity * delta,
		look_input.y * controller_look_sensitivity * delta
	)


func _rotate_camera(
	yaw_amount: float,
	pitch_amount: float
) -> void:
	rotate_y(-yaw_amount)

	camera_pitch -= pitch_amount
	camera_pitch = clamp(
		camera_pitch,
		deg_to_rad(minimum_pitch),
		deg_to_rad(maximum_pitch)
	)

	head.rotation.x = camera_pitch

	_apply_arm_sway_input(
		yaw_amount,
		pitch_amount
	)


func _toggle_mouse_capture() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
func _handle_shooting(delta: float) -> void:
	shot_cooldown = maxf(shot_cooldown - delta, 0.0)

	if not Input.is_action_pressed("shoot"):
		return

	if shot_cooldown > 0.0:
		return

	shot_cooldown = 1.0 / shots_per_second
	_fire_shot()

func _play_recoil() -> void:
	if not is_instance_valid(arm_rig):
		return

	if is_instance_valid(recoil_tween):
		recoil_tween.kill()

	if is_aiming:
		active_recoil_rotation = recoil_x_rot_ads
		active_recoil_position = recoil_z_pos_ads
	else:
		active_recoil_rotation = recoil_x_rot
		active_recoil_position = recoil_z_pos

	var recoil_duration := 1.0 / maxf(
		shots_per_second,
		0.01
	)

	var kick_duration := (
		recoil_duration
		* recoil_kick_fraction
	)

	var return_duration := (
		recoil_duration
		- kick_duration
	)

	recoil_tween = create_tween()

	recoil_tween.tween_method(
		_set_recoil_weight,
		recoil_weight,
		1.0,
		kick_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)

	recoil_tween.tween_method(
		_set_recoil_weight,
		1.0,
		0.0,
		return_duration
	).set_trans(
		Tween.TRANS_QUAD
	).set_ease(
		Tween.EASE_OUT
	)


func _set_recoil_weight(weight: float) -> void:
	recoil_weight = weight

	arm_rig.position = (
		arm_rig_start_position
		+ Vector3(
			0.0,
			0.0,
			active_recoil_position * recoil_weight
		)
	)

	arm_rig.rotation = (
		arm_rig_start_rotation
		+ Vector3(
			deg_to_rad(
				active_recoil_rotation
				* recoil_weight
			),
			0.0,
			0.0
		)
	)

func _fire_shot() -> void:
	_play_recoil()

	shoot_player.play()

	var trace_end := shoot_ray_cast.to_global(
		shoot_ray_cast.target_position
	)

	if shoot_ray_cast.is_colliding():
		trace_end = shoot_ray_cast.get_collision_point()

		var hit_effect = hit_scene.instantiate()
		get_tree().current_scene.add_child(hit_effect)
		hit_effect.global_position = trace_end

		var target := shoot_ray_cast.get_collider()

		if is_instance_valid(target) and target.has_method("take_hit"):
			target.take_hit(shot_damage)

	_create_tracer(
		rifle_muzzle.global_position,
		trace_end
	)
	
func _create_tracer(
	start_position: Vector3,
	end_position: Vector3
) -> void:
	if not is_instance_valid(tracer_scene):
		return

	var tracer := tracer_scene.instantiate()

	if tracer is not HitscanTracer:
		tracer.queue_free()
		return

	get_tree().current_scene.add_child(tracer)

	tracer.setup(
		start_position,
		end_position
	)

func _handle_ads_input(event: InputEvent) -> void:
	if event.is_action_pressed("ads"):
		_start_ads()

	if event.is_action_released("ads"):
		_stop_ads()


func _start_ads() -> void:
	if is_aiming:
		return

	is_aiming = true

	var previous_position: float

	if ads_animation_player.current_animation == "":
		previous_position = 0.0
	else:
		previous_position = (
			ads_animation_player.current_animation_position
		)

	var was_playing_ads := (
		ads_animation_player.current_animation == "ads"
	)

	ads_animation_player.play("ads")

	if was_playing_ads:
		ads_animation_player.seek(
			previous_position,
			true
		)

	_tween_camera_fov(
		ads_fov
	)


func _stop_ads() -> void:
	if not is_aiming:
		return

	is_aiming = false

	var previous_position := (
		ads_animation_player.current_animation_position
	)

	var was_playing_ads := (
		ads_animation_player.current_animation == "ads"
	)

	ads_animation_player.play_backwards("ads")

	if was_playing_ads:
		ads_animation_player.seek(
			previous_position,
			true
		)

	_tween_camera_fov(
		normal_fov
	)

func _tween_camera_fov(target_fov: float) -> void:
	if is_instance_valid(fov_tween):
		fov_tween.kill()

	var full_fov_difference := absf(
		normal_fov - ads_fov
	)

	var remaining_difference := absf(
		camera.fov - target_fov
	)

	var duration := ads_fov_transition_duration

	if full_fov_difference > 0.001:
		duration *= (
			remaining_difference
			/ full_fov_difference
		)

	if duration <= 0.0:
		camera.fov = target_fov
		return

	fov_tween = create_tween()

	fov_tween.tween_property(
		camera,
		"fov",
		target_fov,
		duration
	).set_trans(
		Tween.TRANS_SINE
	).set_ease(
		Tween.EASE_IN_OUT
	)

func _apply_arm_sway_input(
	yaw_amount: float,
	pitch_amount: float
) -> void:
	var maximum_rotation := deg_to_rad(
		maximum_sway_rotation
	)

	arm_sway_rotation_target.x = clamp(
		pitch_amount * sway_rotation_amount,
		-maximum_rotation,
		maximum_rotation
	)

	arm_sway_rotation_target.y = clamp(
		yaw_amount * sway_rotation_amount,
		-maximum_rotation,
		maximum_rotation
	)

	arm_sway_rotation_target.z = clamp(
		yaw_amount * sway_roll_amount,
		-maximum_rotation,
		maximum_rotation
	)

	arm_sway_position_target.x = clamp(
		-yaw_amount * sway_position_amount,
		-maximum_sway_position,
		maximum_sway_position
	)

	arm_sway_position_target.y = clamp(
		pitch_amount * sway_position_amount,
		-maximum_sway_position,
		maximum_sway_position
	)


func _update_arm_sway(delta: float) -> void:
	var follow_weight: float = 1.0 - exp(
		-sway_follow_speed * delta
	)

	var return_weight: float = 1.0 - exp(
		-sway_return_speed * delta
	)

	var movement_offset: Dictionary = _get_movement_bob(delta)
	var breathing_offset: Dictionary = _get_breathing_offset(delta)

	var target_position = (
		arms_start_position
		+ arm_sway_position_target
		+ movement_offset.position
		+ breathing_offset.position
	)

	var target_rotation = (
		arms_start_rotation
		+ arm_sway_rotation_target
		+ movement_offset.rotation
		+ breathing_offset.rotation
	)

	arms.position = arms.position.lerp(
		target_position,
		follow_weight
	)

	arms.rotation = arms.rotation.lerp(
		target_rotation,
		follow_weight
	)

	arm_sway_rotation_target = (
		arm_sway_rotation_target.lerp(
			Vector3.ZERO,
			return_weight
		)
	)

	arm_sway_position_target = (
		arm_sway_position_target.lerp(
			Vector3.ZERO,
			return_weight
		)
	)

func _get_movement_bob(delta: float) -> Dictionary:
	var horizontal_velocity: Vector2 = Vector2(
		velocity.x,
		velocity.z
	)

	var horizontal_speed: float = horizontal_velocity.length()

	var is_moving: bool = (
		is_on_floor()
		and horizontal_speed > 0.1
	)

	var target_bob_weight: float = 1.0 if is_moving else 0.0

	bob_weight = move_toward(
		bob_weight,
		target_bob_weight,
		bob_transition_speed * delta
	)

	if is_moving:
		var speed_ratio: float = clampf(
			horizontal_speed / move_speed,
			0.0,
			1.25
		)

		bob_time += (
			delta
			* bob_frequency
			* TAU
			* speed_ratio
		)

	var horizontal_wave: float = sin(bob_time)
	var vertical_wave = abs(sin(bob_time))

	var position_offset: Vector3 = Vector3(
		horizontal_wave * bob_horizontal_amount,
		vertical_wave * bob_vertical_amount,
		0.0
	)

	# The arms tilt slightly from side to side with each step.
	var rotation_offset: Vector3 = Vector3(
		0.0,
		0.0,
		deg_to_rad(
			-horizontal_wave * bob_rotation_amount
		)
	)

	return {
		"position": position_offset * bob_weight,
		"rotation": rotation_offset * bob_weight
	}


func _get_breathing_offset(delta: float) -> Dictionary:
	breathing_time += (
		delta
		* breathing_frequency
		* TAU
	)

	# Breathing fades out while movement bobbing fades in.
	var breathing_weight: float = 1.0 - bob_weight
	var breathing_wave: float = sin(breathing_time)

	var position_offset: Vector3 = Vector3(
		breathing_wave * breathing_horizontal_amount,
		breathing_wave * breathing_vertical_amount,
		0.0
	)

	var rotation_offset: Vector3 = Vector3(
		deg_to_rad(
			breathing_wave * breathing_rotation_amount
		),
		0.0,
		0.0
	)

	return {
		"position": position_offset * breathing_weight,
		"rotation": rotation_offset * breathing_weight
	}
