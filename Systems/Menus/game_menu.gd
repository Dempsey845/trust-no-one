class_name GameMenu
extends Control


@export_category("Scene References")
@export var settings_menu: SettingsMenu
@export_file("*.tscn") var main_menu_scene: String = (
	"res://Systems/Menus/main_menu.tscn"
)

@onready var resume_button: Button = %ResumeButton
@onready var settings_button: Button = %SettingsButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var quit_button: Button = %QuitButton
@onready var menu_panel: Panel = %MenuPanel

var is_open: bool = false
var settings_are_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	resume_button.pressed.connect(_close_menu)
	settings_button.pressed.connect(_open_settings)
	main_menu_button.pressed.connect(_return_to_main_menu)
	quit_button.pressed.connect(_quit_game)

	_setup_focus_navigation()

	if is_instance_valid(settings_menu):
		settings_menu.closed.connect(_on_settings_closed)

	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("pause"):
		return

	get_viewport().set_input_as_handled()

	if settings_are_open:
		return

	if is_open:
		_close_menu()
	else:
		_open_menu()


func _open_menu() -> void:
	if is_open:
		return

	is_open = true
	settings_are_open = false

	show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	modulate.a = 0.0
	menu_panel.scale = Vector2(0.94, 0.94)

	await get_tree().process_frame

	menu_panel.pivot_offset = menu_panel.size * 0.5

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)

	tween.tween_property(
		self,
		"modulate:a",
		1.0,
		0.15
	)

	tween.tween_property(
		menu_panel,
		"scale",
		Vector2.ONE,
		0.2
	).set_trans(
		Tween.TRANS_BACK
	).set_ease(
		Tween.EASE_OUT
	)

	resume_button.grab_focus()


func _close_menu() -> void:
	if not is_open or settings_are_open:
		return

	is_open = false

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)

	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		0.12
	)

	tween.tween_property(
		menu_panel,
		"scale",
		Vector2(0.97, 0.97),
		0.12
	)

	await tween.finished

	hide()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_settings() -> void:
	if not is_instance_valid(settings_menu):
		push_error("GameMenu has no SettingsMenu assigned.")
		return

	settings_are_open = true
	hide()

	settings_menu.show_menu(true)


func _on_settings_closed() -> void:
	if not is_open:
		return

	settings_are_open = false
	show()

	modulate.a = 1.0
	menu_panel.scale = Vector2.ONE
	settings_button.grab_focus()


func _return_to_main_menu() -> void:
	if main_menu_scene.is_empty():
		push_error("No main menu scene has been configured.")
		return

	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	get_tree().change_scene_to_file(
		main_menu_scene
	)


func _quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()


func _setup_focus_navigation() -> void:
	var buttons: Array[Button] = [
		resume_button,
		settings_button,
		main_menu_button,
		quit_button
	]

	for index in buttons.size():
		var button := buttons[index]

		var previous_button := buttons[
			posmod(index - 1, buttons.size())
		]

		var next_button := buttons[
			(index + 1) % buttons.size()
		]

		button.focus_neighbor_top = previous_button.get_path()
		button.focus_neighbor_bottom = next_button.get_path()