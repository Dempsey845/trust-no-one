class_name ArmRig
extends Node3D

signal surge_complete

@onready var surge_particles: SurgeParticles = %SurgeParticles
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var surge_hit_player: AudioStreamPlayer = $SurgeHitPlayer

func play_surge():
	animation_player.speed_scale = 2.0
	animation_player.play("Surge")
	await get_tree().create_timer(0.8).timeout
	surge_particles.play()
	surge_hit_player.play()
	await animation_player.animation_finished
	animation_player.speed_scale = 1.0
	animation_player.play("RifleHold")
	surge_complete.emit()
