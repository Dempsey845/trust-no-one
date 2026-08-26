class_name SurgeParticles
extends Node3D

@onready var electricity: GPUParticles3D = $Electricity

func play(destroy_on_complete: bool = false):
    electricity.emitting = true

    if destroy_on_complete:
        await electricity.finished
        queue_free()