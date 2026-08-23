class_name MuzzleFlash
extends Node3D

@onready var flash_core: GPUParticles3D = $FlashCore
@onready var energy_streaks: GPUParticles3D = $EnergyStreaks
@onready var side_sparks: GPUParticles3D = $SideSparks

func play():
    flash_core.emitting = true
    energy_streaks.emitting = true
    side_sparks.emitting = true