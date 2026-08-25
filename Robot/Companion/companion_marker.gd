extends MeshInstance3D

@export_color_no_alpha var corrupted_emission_color: Color

@onready var robot: Robot = get_parent()
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var emission_material: StandardMaterial3D = get_active_material(0)

var shown: bool

var base_emission_color: Color

func _ready() -> void:
    if robot.starting_allegiance != Robot.Allegiance.COMPANION:
        queue_free.call_deferred()
        return

    robot.damage_taken.connect(_on_robot_damage_taken)
    robot.health_changed.connect(_on_robot_health_changed)

    base_emission_color = emission_material.emission

    _show_marker()

func _show_marker():
    animation_player.play("show")
    shown = true

func _hide_marker():
    animation_player.play_backwards("show")
    shown = false

func _on_robot_damage_taken():
    if shown and !animation_player.is_playing():
        animation_player.play("hit")

func _on_robot_health_changed(_current, _maximum):
    if robot.is_corrupted_companion:
        emission_material.emission = corrupted_emission_color
    else:
        emission_material.emission = base_emission_color