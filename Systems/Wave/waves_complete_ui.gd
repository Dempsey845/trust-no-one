class_name WavesCompleteUI
extends Control


@export_category("References")
@export var wave_manager: WaveManager

@export_category("Scenes")
@export_file("*.tscn") var main_menu_scene: String = (
	"res://Systems/Menus/main_menu.tscn"
)

@export_category("Animation")
@export var popup_duration: float = 0.35
@export var input_delay: float = 0.4

@onready var popup_panel: Panel = %PopupPanel
@onready var wave_value: Label = %WaveValue
@onready var retry_button: Button = %RetryButton
@onready var main_menu_button: Button = %MainMenuButton
@onready var quit_button: Button = %QuitButton

var selection_locked: bool = true
var completion_generation: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	retry_button.pressed.connect(_restart_game)
	main_menu_button.pressed.connect(_return_to_main_menu)
	quit_button.pressed.connect(_quit_game)

	_setup_focus_navigation()

	if is_instance_valid(wave_manager):
		wave_manager.all_waves_completed.connect(
			_on_all_waves_completed
		)
	else:
		push_warning(
			"WavesCompleteUI has no WaveManager assigned."
		)

	hide()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or selection_locked:
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_return_to_main_menu()


func _on_all_waves_completed() -> void:
	show_completion()


func show_completion() -> void:
	if visible:
		return

	completion_generation += 1
	var generation := completion_generation

	selection_locked = true
	_set_buttons_disabled(true)

	if is_instance_valid(wave_manager):
		wave_value.text = str(wave_manager.current_wave)
	else:
		wave_value.text = "--"

	show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	modulate.a = 0.0
	popup_panel.scale = Vector2(0.88, 0.88)

	await get_tree().process_frame

	popup_panel.pivot_offset = popup_panel.size * 0.5

	var tween := create_tween()
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_parallel(true)

	tween.tween_property(
		self,
		"modulate:a",
		1.0,
		popup_duration * 0.65
	)

	tween.tween_property(
		popup_panel,
		"scale",
		Vector2.ONE,
		popup_duration
	).set_trans(
		Tween.TRANS_BACK
	).set_ease(
		Tween.EASE_OUT
	)

	await get_tree().create_timer(
		input_delay,
		true,
		false,
		true
	).timeout

	if generation != completion_generation:
		return

	await _wait_for_inputs_to_release()

	if generation != completion_generation:
		return

	selection_locked = false
	_set_buttons_disabled(false)
	retry_button.grab_focus()


func _wait_for_inputs_to_release() -> void:
	while (
		Input.is_action_pressed("ui_accept")
		or Input.is_action_pressed("shoot")
	):
		await get_tree().process_frame


func _set_buttons_disabled(disabled: bool) -> void:
	retry_button.disabled = disabled
	main_menu_button.disabled = disabled
	quit_button.disabled = disabled


func _restart_game() -> void:
	if selection_locked:
		return

	selection_locked = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	get_tree().reload_current_scene()


func _return_to_main_menu() -> void:
	if selection_locked:
		return

	if main_menu_scene.is_empty():
		push_error(
			"WavesCompleteUI has no main menu scene configured."
		)
		return

	selection_locked = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	get_tree().change_scene_to_file(
		main_menu_scene
	)


func _quit_game() -> void:
	if selection_locked:
		return

	selection_locked = true
	get_tree().paused = false
	get_tree().quit()


func _setup_focus_navigation() -> void:
	var buttons: Array[Button] = [
		retry_button,
		main_menu_button,
		quit_button
	]

	for index in buttons.size():
		var previous_button := buttons[
			posmod(index - 1, buttons.size())
		]

		var next_button := buttons[
			(index + 1) % buttons.size()
		]

		buttons[index].focus_neighbor_top = (
			previous_button.get_path()
		)

		buttons[index].focus_neighbor_bottom = (
			next_button.get_path()
		)