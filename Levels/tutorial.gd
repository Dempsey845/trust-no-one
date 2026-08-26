extends Node3D

@export var targets: Array[Node3D]

@export var range_back_stop: Node3D

@export var game_scene: PackedScene

const MIN_TARGETS_HIT: int = 3

@onready var exit_area: Area3D = $ExitArea

var targets_hit: int

func _ready() -> void:
    for target in targets:
        target.tree_exited.connect(_on_target_exit_tree, CONNECT_ONE_SHOT)

    exit_area.body_entered.connect(_on_body_entered_exit_area)
        
func _on_target_exit_tree():
    targets_hit += 1

    if targets_hit >= MIN_TARGETS_HIT:
        range_back_stop.queue_free()

func _on_body_entered_exit_area(body: Node3D):
    if body is Player:
        get_tree().change_scene_to_packed.call_deferred(game_scene)