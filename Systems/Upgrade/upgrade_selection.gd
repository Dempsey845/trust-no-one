class_name UpgradeSelection
extends Control


signal upgrade_selected(upgrade: Dictionary)

@export var player: Player

var selection_input_delay: float = 1.0

@onready var popup_panel: Panel = %PopupPanel
@onready var upgrade_player: AudioStreamPlayer = $UpgradePlayer
@onready var option_buttons: Array[Button] = [
	%UpgradeOption1,
	%UpgradeOption2,
	%UpgradeOption3
]

var current_upgrades: Array[Dictionary] = []
var previously_paused: bool = false
var selection_locked: bool = false
var popup_generation: int = 0

func _ready() -> void:
	for index in option_buttons.size():
		option_buttons[index].pressed.connect(
			_on_option_selected.bind(index)
		)

	hide()


func show_upgrades(upgrades: Array) -> void:
	if upgrades.is_empty():
		return

	if player.player_health.is_dead:
		return

	current_upgrades.clear()

	for upgrade in upgrades:
		if upgrade is Dictionary:
			current_upgrades.append(upgrade)

	if current_upgrades.is_empty():
		return

	popup_generation += 1
	var current_generation := popup_generation

	selection_locked = true
	previously_paused = get_tree().paused

	_update_cards()

	for button in option_buttons:
		button.disabled = true
		button.release_focus()

	show()
	get_tree().paused = true

	modulate.a = 0.0
	popup_panel.scale = Vector2(0.92, 0.92)

	await get_tree().process_frame

	if current_generation != popup_generation:
		return

	popup_panel.pivot_offset = (
		popup_panel.size * 0.5
	)

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		self,
		"modulate:a",
		1.0,
		0.2
	)

	tween.tween_property(
		popup_panel,
		"scale",
		Vector2.ONE,
		0.25
	).set_trans(
		Tween.TRANS_BACK
	).set_ease(
		Tween.EASE_OUT
	)

	await get_tree().create_timer(
		selection_input_delay,
		true
	).timeout

	if current_generation != popup_generation:
		return

	if not visible:
		return

	await _wait_for_selection_input_release(
		current_generation
	)

	if current_generation != popup_generation:
		return

	selection_locked = false

	for button in option_buttons:
		if button.visible:
			button.disabled = false

	for button in option_buttons:
		if button.visible:
			button.grab_focus()
			break

func _wait_for_selection_input_release(generation: int) -> void:
	while (
		Input.is_action_pressed("ui_accept")
		or Input.is_mouse_button_pressed(
			MOUSE_BUTTON_LEFT
		)
	):
		if generation != popup_generation:
			return

		await get_tree().process_frame

func _update_cards() -> void:
	for index in option_buttons.size():
		var button := option_buttons[index]

		if index >= current_upgrades.size():
			button.hide()
			button.disabled = true
			continue

		button.show()
		button.disabled = false

		_set_card(
			button,
			current_upgrades[index]
		)


func _set_card(
	button: Button,
	upgrade: Dictionary
) -> void:
	var content := button.get_node(
		"Content"
	)

	var icon_label := content.get_node(
		"Icon"
	) as Label

	var type_label := content.get_node(
		"Type"
	) as Label

	var title_label := content.get_node(
		"Title"
	) as Label

	var description_label := content.get_node(
		"Description"
	) as Label

	icon_label.text = upgrade.get(
		"icon",
		"◆"
	)

	type_label.text = upgrade.get(
		"type",
		"SYSTEM UPGRADE"
	)

	title_label.text = upgrade.get(
		"title",
		"UNKNOWN UPGRADE"
	)

	description_label.text = upgrade.get(
		"description",
		"No upgrade information available."
	)


func _on_option_selected(index: int) -> void:
	if selection_locked:
		return

	if index < 0 or index >= current_upgrades.size():
		return

	upgrade_player.play()

	selection_locked = true

	for button in option_buttons:
		button.disabled = true

	var selected_upgrade := current_upgrades[index]

	upgrade_selected.emit(
		selected_upgrade
	)

	await _close_popup()


func _close_popup() -> void:
	popup_generation += 1

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		0.15
	)

	tween.tween_property(
		popup_panel,
		"scale",
		Vector2(0.96, 0.96),
		0.15
	)

	await tween.finished

	hide()
	get_tree().paused = previously_paused