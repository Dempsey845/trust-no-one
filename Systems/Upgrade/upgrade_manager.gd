class_name UpgradeManager
extends Node


signal selection_started
signal upgrade_applied(upgrade: Dictionary)
signal selection_finished


@export_category("References")
@export var upgrade_selection: UpgradeSelection
@export var player: Player

@export_category("Selection")
@export_range(1, 3) var offered_upgrade_count: int = 3

@onready var player_health: PlayerHealth = player.get_node("PlayerHealth")

var upgrade_pool: Array[Dictionary] = []
var upgrade_levels: Dictionary = {}

var selection_open: bool = false
var previous_mouse_mode: Input.MouseMode


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_create_upgrade_pool()

	if is_instance_valid(upgrade_selection):
		upgrade_selection.upgrade_selected.connect(
			_on_upgrade_selected
		)


func offer_upgrade_selection(wave_number: int) -> void:
	if selection_open:
		return

	if not is_instance_valid(upgrade_selection):
		push_error(
			"UpgradeManager has no UpgradeSelection assigned."
		)
		return

	if not is_instance_valid(player):
		push_error(
			"UpgradeManager has no Player assigned."
		)
		return

	var offered_upgrades := _get_random_upgrades(
		offered_upgrade_count,
		wave_number
	)

	if offered_upgrades.is_empty():
		selection_finished.emit()
		return

	selection_open = true
	previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	selection_started.emit()

	upgrade_selection.show_upgrades(
		offered_upgrades
	)


func _get_random_upgrades(
	amount: int,
	wave_number: int
) -> Array[Dictionary]:
	var available_upgrades: Array[Dictionary] = []

	for upgrade in upgrade_pool:
		if _is_upgrade_available(upgrade, wave_number):
			available_upgrades.append(
				_create_display_upgrade(upgrade)
			)

	available_upgrades.shuffle()

	var selected_upgrades: Array[Dictionary] = []
	var selection_count := mini(
		amount,
		available_upgrades.size()
	)

	for index in selection_count:
		selected_upgrades.append(
			available_upgrades[index]
		)

	return selected_upgrades


func _is_upgrade_available(
	upgrade: Dictionary,
	wave_number: int
) -> bool:
	var minimum_wave: int = upgrade.get(
		"minimum_wave",
		1
	)

	if wave_number < minimum_wave:
		return false

	var upgrade_id: String = upgrade.get(
		"id",
		""
	)

	var current_level: int = upgrade_levels.get(
		upgrade_id,
		0
	)

	var maximum_level: int = upgrade.get(
		"max_level",
		1
	)

	if current_level >= maximum_level:
		return false

	if upgrade_id == "repair":
		if not is_instance_valid(player_health):
			return false

		if (
			player_health.current_health
			>= player_health.maximum_health
		):
			return false

	return true

func _create_display_upgrade(
	upgrade: Dictionary
) -> Dictionary:
	var display_upgrade := upgrade.duplicate(
		true
	)

	var upgrade_id: String = upgrade.get(
		"id",
		""
	)

	var current_level: int = upgrade_levels.get(
		upgrade_id,
		0
	)

	var maximum_level: int = upgrade.get(
		"max_level",
		1
	)

	if maximum_level > 1 and upgrade_id != "repair":
		display_upgrade["title"] = "%s  MK %d" % [
			upgrade.get("title", "UPGRADE"),
			current_level + 1
		]

	return display_upgrade


func _on_upgrade_selected(
	upgrade: Dictionary
) -> void:
	if not selection_open:
		return

	_apply_upgrade(upgrade)

	upgrade_applied.emit(
		upgrade
	)

	await upgrade_selection.visibility_changed

	selection_open = false
	Input.mouse_mode = previous_mouse_mode

	selection_finished.emit()


func _apply_upgrade(upgrade: Dictionary) -> void:
	var upgrade_id: String = upgrade.get(
		"id",
		""
	)

	if upgrade_id != "repair":
		upgrade_levels[upgrade_id] = (
			upgrade_levels.get(upgrade_id, 0) + 1
		)

	match upgrade_id:
		"weapon_damage":
			player.shot_damage *= 1.2

		"fire_rate":
			player.shots_per_second *= 1.15

		"movement_speed":
			player.move_speed *= 1.1

		"maximum_health":
			if is_instance_valid(player_health):
				player_health.increase_maximum_health(
					20.0
				)

		"jump_power":
			player.jump_velocity *= 1.1

		"repair":
			if is_instance_valid(player_health):
				player_health.restore_health(
					35.0
				)

		"damage_resistance":
			if is_instance_valid(player_health):
				player_health.invulnerability_duration += 0.05

		"surge_attack":
			player.unlocked_surge_attack = true


func _create_upgrade_pool() -> void:
	upgrade_pool = [
		{
			"id": "weapon_damage",
			"icon": "◆",
			"type": "WEAPON UPGRADE",
			"title": "AMPLIFIED OUTPUT",
			"description": (
				"Increase stabiliser damage by 20%."
			),
			"max_level": 5,
			"minimum_wave": 1
		},
		{
			"id": "fire_rate",
			"icon": "»",
			"type": "WEAPON UPGRADE",
			"title": "OVERCLOCKED SHOTS",
			"description": (
				"Increase weapon fire rate by 15%."
			),
			"max_level": 5,
			"minimum_wave": 1
		},
		{
			"id": "movement_speed",
			"icon": "✦",
			"type": "MOBILITY UPGRADE",
			"title": "SERVO BOOST",
			"description": (
				"Increase movement speed by 10%."
			),
			"max_level": 5,
			"minimum_wave": 1
		},
		{
			"id": "maximum_health",
			"icon": "⬢",
			"type": "DEFENCE UPGRADE",
			"title": "REINFORCED CORE",
			"description": (
				"Increase maximum health by 20."
			),
			"max_level": 5,
			"minimum_wave": 1
		},
		{
			"id": "jump_power",
			"icon": "↑",
			"type": "MOBILITY UPGRADE",
			"title": "KINETIC ACTUATORS",
			"description": (
				"Increase jump power by 10%."
			),
			"max_level": 3,
			"minimum_wave": 1
		},
		{
			"id": "damage_resistance",
			"icon": "⬡",
			"type": "DEFENCE UPGRADE",
			"title": "PHASE BUFFER",
			"description": (
				"Increase the delay between incoming "
				+ "damage by 0.05 seconds."
			),
			"max_level": 4,
			"minimum_wave": 1
		},
		{
			"id": "repair",
			"icon": "+",
			"type": "REPAIR PROTOCOL",
			"title": "EMERGENCY REPAIR",
			"description": (
				"Immediately restore 35 health."
			),
			"max_level": 999,
			"minimum_wave": 1
		},
		{
			"id": "surge_attack",
			"icon": "Ω",
			"type": "ABILITY",
			"title": "SURGE ATTACK",
			"description": (
				"Pressing F/■/X on a target causes a surge!"
			),
			"max_level": 1,
			"minimum_wave": 5
		}
	]