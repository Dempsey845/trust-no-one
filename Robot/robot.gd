class_name Robot
extends CharacterBody3D


signal state_changed(new_state: State)
signal allegiance_changed(new_allegiance: Allegiance)
signal health_changed(current: float, maximum: float)
signal damage_taken
signal corruption_changed(current: float, required: float)
signal fired(origin: Vector3, target_position: Vector3)
signal corrupted
signal cleansed
signal defeated


enum Allegiance {
	COMPANION,
	HOSTILE
}


enum State {
	FOLLOWING,
	CHASING,
	ATTACKING,
	CORRUPTING,
	STUNNED
}


@export_category("Setup")
@export var starting_allegiance: Allegiance = Allegiance.HOSTILE

@export_category("References")
@export var player: Node3D
@export var navigation_agent: NavigationAgent3D
@export var muzzle: Marker3D
@export var muzzle_left: Marker3D
@export var muzzle_right: Marker3D
@export var muzzle_flash: MuzzleFlash
@export var visual: Node3D

@export_category("Health")
@export var maximum_health: float = 50.0
@export_range(0.0, 1.0) var cleansed_health_fraction: float = 0.4

@export_category("Movement")
@export var move_speed: float = 5.0
@export var acceleration: float = 18.0
@export var rotation_speed: float = 8.0
@export var gravity: float = 22.0
@export var follow_distance: float = 3.0
@export var maximum_follow_distance: float = 25.0

@export_category("Navigation")
@export var navigation_update_interval: float = 0.2
@export var navigation_target_threshold: float = 0.75
@export var waypoint_reached_distance: float = 1.25

@export_category("Combat")
@export var projectile_scene: PackedScene
@export var projectile_speed: float = 18.0
@export var projectile_lifetime: float = 4.0
@export var attack_damage: float = 4.0
@export var attacks_per_second: float = 1.5
@export var attack_range: float = 18.0
@export var target_search_range: float = 24.0
@export var target_search_interval: float = 0.25
@export_flags_3d_physics var attack_collision_mask: int = 1

@export_category("Corruption")
@export var corruption_duration: float = 1.25
@export var cleansing_required: float = 12.0
@export var corrupted_health: float = 35.0

@onready var hit_player: AudioStreamPlayer3D = $HitPlayer
@onready var shoot_player: AudioStreamPlayer3D = $ShootPlayer
@onready var surge_particles: SurgeParticles = $SurgeParticles
@onready var corrupt_player: AudioStreamPlayer3D = $CorruptPlayer

var allegiance: Allegiance
var current_state: State = State.STUNNED
var current_health: float
var cleansing_progress: float = 0.0

var navigation_update_timer: float = 0.0
var last_navigation_target: Vector3
var has_navigation_target: bool = false

var current_target: Node3D
var attack_cooldown: float = 0.0
var search_cooldown: float = 0.0
var corruption_timer: float = 0.0
var is_corrupted_companion: bool = false

var death_scene: PackedScene = preload("uid://ssm4j7vs4oo6")


func _ready() -> void:
	current_health = maximum_health

	if is_instance_valid(navigation_agent):
		navigation_agent.path_desired_distance = (
			waypoint_reached_distance
		)

		navigation_agent.target_desired_distance = 1.5

	_set_allegiance(starting_allegiance)

	health_changed.emit(
		current_health,
		maximum_health
	)


func _physics_process(delta: float) -> void:
	_update_cooldowns(delta)
	_apply_gravity(delta)

	match current_state:
		State.FOLLOWING:
			_process_following(delta)

		State.CHASING:
			_process_chasing(delta)

		State.ATTACKING:
			_process_attacking(delta)

		State.CORRUPTING:
			_process_corrupting(delta)

		State.STUNNED:
			_slow_down(delta)

	move_and_slide()


func configure(
	new_allegiance: Allegiance,
	player_reference: Node3D
) -> void:
	starting_allegiance = new_allegiance
	player = player_reference

	if is_node_ready():
		_set_allegiance(new_allegiance)


func _process_following(delta: float) -> void:
	if allegiance != Allegiance.COMPANION:
		_change_state(State.CHASING)
		return

	current_target = _find_nearest_opponent()

	if is_instance_valid(current_target):
		_change_state(State.CHASING)
		return

	if not is_instance_valid(player):
		_slow_down(delta)
		return

	var distance_to_player := global_position.distance_to(
		player.global_position
	)

	if distance_to_player > maximum_follow_distance:
		global_position = _get_recovery_position()
		velocity = Vector3.ZERO
		return

	if distance_to_player > follow_distance:
		_move_towards_position(
			player.global_position,
			delta
		)
	else:
		_slow_down(delta)
		_rotate_towards_position(
			player.global_position,
			delta
		)


func _process_chasing(delta: float) -> void:
	if not _is_valid_opponent(current_target):
		current_target = _find_nearest_opponent()

	if not is_instance_valid(current_target):
		_return_to_default_state()
		return

	var target_position := _get_target_position(
		current_target
	)

	var distance_to_target := global_position.distance_to(
		target_position
	)

	if (
		distance_to_target <= attack_range
		and _has_line_of_sight(current_target)
	):
		_change_state(State.ATTACKING)
		return

	_move_towards_position(
		target_position,
		delta
	)


func _process_attacking(delta: float) -> void:
	if not _is_valid_opponent(current_target):
		current_target = _find_nearest_opponent()

		if not is_instance_valid(current_target):
			_return_to_default_state()
			return

	var target_position := _get_target_position(
		current_target
	)

	var distance_to_target := global_position.distance_to(
		target_position
	)

	_rotate_towards_position(
		target_position,
		delta
	)

	if (
		distance_to_target > attack_range
		or not _has_line_of_sight(current_target)
	):
		_change_state(State.CHASING)
		return

	_slow_down(delta)
	_try_attack(current_target)

	if search_cooldown <= 0.0:
		search_cooldown = target_search_interval

		var closer_target := _find_nearest_opponent()

		if is_instance_valid(closer_target):
			current_target = closer_target


func _process_corrupting(delta: float) -> void:
	_slow_down(delta)

	corruption_timer -= delta

	if corruption_timer <= 0.0:
		_finish_corruption()


func _change_state(new_state: State) -> void:
	if current_state == new_state:
		return

	current_state = new_state

	match current_state:
		State.FOLLOWING:
			current_target = null
			has_navigation_target = false

		State.CHASING:
			has_navigation_target = false

			if not _is_valid_opponent(current_target):
				current_target = _find_nearest_opponent()

		State.ATTACKING:
			pass

		State.CORRUPTING:
			current_target = null
			has_navigation_target = false
			corruption_timer = corruption_duration
			velocity.x = 0.0
			velocity.z = 0.0

		State.STUNNED:
			current_target = null
			has_navigation_target = false

	state_changed.emit(current_state)


func _set_allegiance(new_allegiance: Allegiance) -> void:
	allegiance = new_allegiance
	current_target = null

	remove_from_group("robot_companions")
	remove_from_group("hostile_robots")

	match allegiance:
		Allegiance.COMPANION:
			add_to_group("robot_companions")
			_change_state(State.FOLLOWING)

		Allegiance.HOSTILE:
			add_to_group("hostile_robots")
			_change_state(State.CHASING)

	allegiance_changed.emit(allegiance)


func take_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	if current_state == State.CORRUPTING:
		return

	if allegiance != Allegiance.COMPANION:
		return

	current_health = maxf(
		current_health - amount,
		0.0
	)

	health_changed.emit(
		current_health,
		maximum_health
	)

	if current_health <= 0.0:
		_start_corrupting()

	damage_taken.emit()

func take_hit(amount: float) -> void:
	if amount <= 0.0:
		return

	if allegiance != Allegiance.HOSTILE:
		return

	if is_corrupted_companion:
		cleansing_progress = minf(
			cleansing_progress + amount,
			cleansing_required
		)

		corruption_changed.emit(
			cleansing_progress,
			cleansing_required
		)

		if cleansing_progress >= cleansing_required:
			_cleanse()

		return

	current_health = maxf(
		current_health - amount,
		0.0
	)

	health_changed.emit(
		current_health,
		maximum_health
	)

	hit_player.play()

	if current_health <= 0.0:
		_defeat()


func repair(amount: float) -> void:
	if amount <= 0.0:
		return

	if allegiance != Allegiance.COMPANION:
		return

	if current_state == State.CORRUPTING:
		return

	current_health = minf(
		current_health + amount,
		maximum_health
	)

	health_changed.emit(
		current_health,
		maximum_health
	)


func repair_completely() -> void:
	repair(maximum_health)


func _start_corrupting() -> void:
	if allegiance != Allegiance.COMPANION:
		return

	if current_state == State.CORRUPTING:
		return

	_change_state(State.CORRUPTING)


func _finish_corruption() -> void:
	is_corrupted_companion = true
	current_health = corrupted_health
	cleansing_progress = 0.0

	_set_allegiance(Allegiance.HOSTILE)

	health_changed.emit(
		current_health,
		corrupted_health
	)

	corrupt_player.play()

	corrupted.emit()


func _cleanse() -> void:
	is_corrupted_companion = false
	cleansing_progress = 0.0
	current_health = (
		maximum_health
		* cleansed_health_fraction
	)

	corruption_changed.emit(
		cleansing_progress,
		cleansing_required
	)

	health_changed.emit(
		current_health,
		maximum_health
	)

	_set_allegiance(Allegiance.COMPANION)

	cleansed.emit()


func _defeat() -> void:
	_change_state(State.STUNNED)
	remove_from_group("hostile_robots")
	var death: Node3D = death_scene.instantiate()
	get_tree().current_scene.add_child(death)
	death.global_position = global_position
	death.global_rotation = global_rotation
	defeated.emit()
	queue_free()


func _return_to_default_state() -> void:
	if allegiance == Allegiance.COMPANION:
		_change_state(State.FOLLOWING)
	else:
		current_target = _find_nearest_opponent()
		_change_state(State.CHASING)


func _find_nearest_opponent() -> Node3D:
	var nearest_target: Node3D = null
	var nearest_distance_squared := (
		target_search_range
		* target_search_range
	)

	if allegiance == Allegiance.HOSTILE:
		nearest_target = _consider_target(
			player,
			nearest_target,
			nearest_distance_squared
		)

		if is_instance_valid(nearest_target):
			nearest_distance_squared = global_position.distance_squared_to(
				nearest_target.global_position
			)

	var target_group := (
		"hostile_robots"
		if allegiance == Allegiance.COMPANION
		else "robot_companions"
	)

	for candidate in get_tree().get_nodes_in_group(target_group):
		if candidate is not Node3D:
			continue

		var candidate_node := candidate as Node3D

		var better_target := _consider_target(
			candidate_node,
			nearest_target,
			nearest_distance_squared
		)

		if better_target != nearest_target:
			nearest_target = better_target
			nearest_distance_squared = global_position.distance_squared_to(
				nearest_target.global_position
			)

	return nearest_target


func _consider_target(
	candidate: Node3D,
	current_best: Node3D,
	maximum_distance_squared: float
) -> Node3D:
	if not is_instance_valid(candidate):
		return current_best

	if candidate == self:
		return current_best

	if candidate.has_method("is_targetable"):
		if not candidate.is_targetable():
			return current_best

	var distance_squared := global_position.distance_squared_to(
		candidate.global_position
	)

	if distance_squared >= maximum_distance_squared:
		return current_best

	return candidate


func _is_valid_opponent(target) -> bool:
	if not is_instance_valid(target):
		return false

	if target == self:
		return false

	if target == player:
		return allegiance == Allegiance.HOSTILE

	if allegiance == Allegiance.COMPANION:
		if not target.is_in_group("hostile_robots"):
			return false
	else:
		if not target.is_in_group("robot_companions"):
			return false

	if target.has_method("is_targetable"):
		return target.is_targetable()

	return true


func _move_towards_position(target_position: Vector3, delta: float) -> void:
	var direction: Vector3

	if is_instance_valid(navigation_agent):
		_update_navigation_target(
			target_position
		)

		if navigation_agent.is_navigation_finished():
			_slow_down(delta)
			return

		var next_position := (
			navigation_agent.get_next_path_position()
		)

		direction = (
			next_position - global_position
		)

		direction.y = 0.0

		if direction.length_squared() <= 0.04:
			_slow_down(delta)
			return
	else:
		direction = (
			target_position - global_position
		)

		direction.y = 0.0

	if direction.length_squared() <= 0.001:
		_slow_down(delta)
		return

	direction = direction.normalized()

	var target_velocity := direction * move_speed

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

	_rotate_towards_position(
		global_position + direction,
		delta
	)

func _update_navigation_target(target_position: Vector3) -> void:
	var target_moved_enough := (
		not has_navigation_target
		or last_navigation_target.distance_squared_to(
			target_position
		) > navigation_target_threshold * navigation_target_threshold
	)

	if (
		not target_moved_enough
		and navigation_update_timer > 0.0
	):
		return

	navigation_agent.target_position = target_position

	last_navigation_target = target_position
	has_navigation_target = true
	navigation_update_timer = navigation_update_interval

func _slow_down(delta: float) -> void:
	velocity.x = move_toward(
		velocity.x,
		0.0,
		acceleration * delta
	)

	velocity.z = move_toward(
		velocity.z,
		0.0,
		acceleration * delta
	)


func _rotate_towards_position(
	target_position: Vector3,
	delta: float
) -> void:
	var direction := target_position - global_position
	direction.y = 0.0

	if direction.length_squared() <= 0.001:
		return

	direction = direction.normalized()

	var target_rotation := atan2(
		-direction.x,
		-direction.z
	)

	rotation.y = lerp_angle(
		rotation.y,
		target_rotation,
		rotation_speed * delta
	)


func _try_attack(target: Node3D) -> void:
	if attack_cooldown > 0.0:
		return

	if not is_instance_valid(target):
		return

	attack_cooldown = 1.0 / maxf(
		attacks_per_second,
		0.01
	)

	var target_position := _get_target_position(target)
	var origin := global_position + Vector3.UP

	if is_instance_valid(muzzle):
		if randf() > 0.5:
			muzzle.global_position = muzzle_left.global_position
		else:
			muzzle.global_position = muzzle_right.global_position

		origin = muzzle.global_position
		fired.emit(
			origin,
			target_position
		)

	if is_instance_valid(muzzle_flash):
		muzzle_flash.play()

	_spawn_projectile(
		origin,
		target_position + Vector3.UP/2
	)


func _spawn_projectile(
	origin: Vector3,
	target_position: Vector3
) -> void:
	if not is_instance_valid(projectile_scene):
		push_warning("Robot has no projectile scene assigned.")
		return

	shoot_player.play()

	var projectile := projectile_scene.instantiate()

	if projectile is not Node3D:
		push_error("Robot projectile scene must inherit Node3D.")
		projectile.queue_free()
		return

	var projectile_node := projectile as Node3D
	var scene_root := get_tree().current_scene

	if not is_instance_valid(scene_root):
		return

	scene_root.add_child(projectile_node)
	projectile_node.global_position = origin

	var direction := (
		target_position - origin
	).normalized()

	if projectile_node.has_method("setup"):
		projectile_node.setup(
			direction,
			attack_damage,
			projectile_speed,
			projectile_lifetime,
			self,
			allegiance == Allegiance.HOSTILE
		)
	else:
		projectile_node.look_at(
			origin + direction,
			Vector3.UP
		)


func _has_line_of_sight(target: Node3D) -> bool:
	if not is_instance_valid(target):
		return false

	var origin := global_position + Vector3.UP

	if is_instance_valid(muzzle):
		origin = muzzle.global_position

	var target_position := _get_target_position(target)

	var query := PhysicsRayQueryParameters3D.create(
		origin,
		target_position,
		attack_collision_mask,
		[get_rid()]
	)

	var result := get_world_3d().direct_space_state.intersect_ray(
		query
	)

	if result.is_empty():
		return true

	var collider = result.get("collider")

	if collider == target:
		return true

	if (
		collider is Node
		and target.is_ancestor_of(collider)
	):
		return true

	return false


func _get_target_position(target: Node3D) -> Vector3:
	return target.global_position + Vector3.UP


func _get_recovery_position() -> Vector3:
	if not is_instance_valid(player):
		return global_position

	var behind_player := player.global_basis.z
	behind_player.y = 0.0
	behind_player = behind_player.normalized()

	return (
		player.global_position
		+ behind_player * follow_distance
	)


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		if velocity.y < 0.0:
			velocity.y = -0.5
	else:
		velocity.y -= gravity * delta


func _update_cooldowns(delta: float) -> void:
	attack_cooldown = maxf(
		attack_cooldown - delta,
		0.0
	)

	search_cooldown = maxf(
		search_cooldown - delta,
		0.0
	)

	navigation_update_timer = maxf(
		navigation_update_timer - delta,
		0.0
	)


func is_targetable() -> bool:
	return (
		current_state != State.CORRUPTING
		and current_state != State.STUNNED
	)
