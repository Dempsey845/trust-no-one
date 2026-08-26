extends AudioStreamPlayer

func _ready() -> void:
    var parent = get_parent()
    if parent is not Button:
        push_error("ButtonClickPlayer parent is not of type Button")
        return
    
    parent.pressed.connect(_on_button_pressed)

func _on_button_pressed():
    play()