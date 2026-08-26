class_name SettingsMenu
extends Control


signal closed


const SETTINGS_PATH := "user://settings.cfg"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440)
]


@export var hide_on_ready: bool = true

@onready var settings_panel: Panel = %SettingsPanel

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider

@onready var master_value: Label = %MasterValue
@onready var music_value: Label = %MusicValue
@onready var sfx_value: Label = %SFXValue

@onready var window_mode: OptionButton = %WindowMode
@onready var resolution: OptionButton = %Resolution
@onready var quality: OptionButton = %Quality
@onready var vsync: CheckButton = %VSync

@onready var apply_button: Button = %ApplyButton
@onready var defaults_button: Button = %DefaultsButton
@onready var back_button: Button = %BackButton

var previous_pause_state: bool = false
var previous_mouse_mode: Input.MouseMode
var menu_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_populate_graphics_options()
	_connect_controls()
	_setup_controller_focus()
	_load_settings()

	if hide_on_ready:
		hide()


func _unhandled_input(event: InputEvent) -> void:
	if not menu_open:
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_menu()


func show_menu(
	pause_game: bool = true
) -> void:
	if menu_open:
		return

	menu_open = true
	previous_pause_state = get_tree().paused
	previous_mouse_mode = Input.mouse_mode

	if pause_game:
		get_tree().paused = true

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	show()
	modulate.a = 0.0
	settings_panel.scale = Vector2(0.94, 0.94)

	await get_tree().process_frame

	settings_panel.pivot_offset = (
		settings_panel.size * 0.5
	)

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		self,
		"modulate:a",
		1.0,
		0.18
	)

	tween.tween_property(
		settings_panel,
		"scale",
		Vector2.ONE,
		0.22
	).set_trans(
		Tween.TRANS_BACK
	).set_ease(
		Tween.EASE_OUT
	)

	master_slider.grab_focus()


func close_menu() -> void:
	if not menu_open:
		return

	menu_open = false

	var tween := create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		0.15
	)

	tween.tween_property(
		settings_panel,
		"scale",
		Vector2(0.97, 0.97),
		0.15
	)

	await tween.finished

	hide()

	get_tree().paused = previous_pause_state
	Input.mouse_mode = previous_mouse_mode

	closed.emit()


func _connect_controls() -> void:
	master_slider.value_changed.connect(
		_on_volume_changed.bind(
			"Master",
			master_value
		)
	)

	music_slider.value_changed.connect(
		_on_volume_changed.bind(
			"Music",
			music_value
		)
	)

	sfx_slider.value_changed.connect(
		_on_volume_changed.bind(
			"SFX",
			sfx_value
		)
	)

	apply_button.pressed.connect(
		_on_apply_pressed
	)

	defaults_button.pressed.connect(
		_on_defaults_pressed
	)

	back_button.pressed.connect(
		close_menu
	)


func _populate_graphics_options() -> void:
	window_mode.clear()
	window_mode.add_item("WINDOWED")
	window_mode.add_item("BORDERLESS")
	window_mode.add_item("FULLSCREEN")

	resolution.clear()

	for resolution_size in RESOLUTIONS:
		resolution.add_item(
			"%d × %d" % [
				resolution_size.x,
				resolution_size.y
			]
		)

	quality.clear()
	quality.add_item("LOW")
	quality.add_item("MEDIUM")
	quality.add_item("HIGH")


func _setup_controller_focus() -> void:
	var controls: Array[Control] = [
		master_slider,
		music_slider,
		sfx_slider,
		window_mode,
		resolution,
		quality,
		vsync,
		apply_button,
		defaults_button,
		back_button
	]

	for index in controls.size():
		var control := controls[index]

		var previous_control := controls[
			posmod(index - 1, controls.size())
		]

		var next_control := controls[
			(index + 1) % controls.size()
		]

		control.focus_neighbor_top = control.get_path_to(
			previous_control
		)

		control.focus_neighbor_bottom = control.get_path_to(
			next_control
		)


func _on_volume_changed(
	value: float,
	bus_name: String,
	value_label: Label
) -> void:
	value_label.text = "%d%%" % roundi(value)

	var bus_index := AudioServer.get_bus_index(
		bus_name
	)

	if bus_index < 0:
		return

	AudioServer.set_bus_mute(
		bus_index,
		value <= 0.0
	)

	AudioServer.set_bus_volume_db(
		bus_index,
		linear_to_db(
			maxf(value / 100.0, 0.0001)
		)
	)


func _on_apply_pressed() -> void:
	_apply_graphics()
	_save_settings()
	close_menu()


func _on_defaults_pressed() -> void:
	master_slider.value = 100.0
	music_slider.value = 80.0
	sfx_slider.value = 100.0

	window_mode.select(0)
	resolution.select(2)
	quality.select(2)
	vsync.button_pressed = true


func _apply_graphics() -> void:
	match window_mode.selected:
		0:
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_WINDOWED
			)

		1:
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_FULLSCREEN
			)

		2:
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
			)

	if window_mode.selected == 0:
		var selected_resolution := RESOLUTIONS[
			resolution.selected
		]

		DisplayServer.window_set_size(
			selected_resolution
		)

		_center_window()

	match quality.selected:
		0:
			get_viewport().scaling_3d_scale = 0.75
			get_viewport().msaa_3d = Viewport.MSAA_DISABLED

		1:
			get_viewport().scaling_3d_scale = 0.9
			get_viewport().msaa_3d = Viewport.MSAA_2X

		2:
			get_viewport().scaling_3d_scale = 1.0
			get_viewport().msaa_3d = Viewport.MSAA_4X

	var vsync_mode := (
		DisplayServer.VSYNC_ENABLED
		if vsync.button_pressed
		else DisplayServer.VSYNC_DISABLED
	)

	DisplayServer.window_set_vsync_mode(
		vsync_mode
	)


func _center_window() -> void:
	var screen_index := DisplayServer.window_get_current_screen()

	var screen_size := DisplayServer.screen_get_size(
		screen_index
	)

	var window_size := DisplayServer.window_get_size()

	DisplayServer.window_set_position(
		(screen_size - window_size) / 2
	)


func _save_settings() -> void:
	var config := ConfigFile.new()

	config.set_value(
		"audio",
		"master",
		master_slider.value
	)

	config.set_value(
		"audio",
		"music",
		music_slider.value
	)

	config.set_value(
		"audio",
		"sfx",
		sfx_slider.value
	)

	config.set_value(
		"graphics",
		"window_mode",
		window_mode.selected
	)

	config.set_value(
		"graphics",
		"resolution",
		resolution.selected
	)

	config.set_value(
		"graphics",
		"quality",
		quality.selected
	)

	config.set_value(
		"graphics",
		"vsync",
		vsync.button_pressed
	)

	var error := config.save(
		SETTINGS_PATH
	)

	if error != OK:
		push_error(
			"Failed to save settings: %s" % error
		)


func _load_settings() -> void:
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)

	if error != OK:
		_on_defaults_pressed()
		return

	master_slider.value = config.get_value(
		"audio",
		"master",
		100.0
	)

	music_slider.value = config.get_value(
		"audio",
		"music",
		80.0
	)

	sfx_slider.value = config.get_value(
		"audio",
		"sfx",
		100.0
	)

	window_mode.select(
		config.get_value(
			"graphics",
			"window_mode",
			0
		)
	)

	resolution.select(
		config.get_value(
			"graphics",
			"resolution",
			2
		)
	)

	quality.select(
		config.get_value(
			"graphics",
			"quality",
			2
		)
	)

	vsync.button_pressed = config.get_value(
		"graphics",
		"vsync",
		true
	)

	_apply_graphics()