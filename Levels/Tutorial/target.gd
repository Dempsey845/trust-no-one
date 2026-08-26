class_name Target
extends StaticBody3D

func take_hit(_damage):
    get_parent().queue_free() 