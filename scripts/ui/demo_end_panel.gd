class_name DemoEndPanel
extends Control
## The demo's end screen: the title on black, out of which the game's name comes (`TitleCard`). It mounts the Layout scene
## `scenes/ui/demo_end.tscn` and stays up until the player asks to go on, which leads to the main menu.

const UiIntentsScript = preload("res://scripts/ui_intents.gd")

@onready var _title := $TitleCard as TitleCard


func _ready() -> void:
	_title.dismissed.connect(_on_title_dismissed)


func _process(delta: float) -> void:
	_title.advance(delta)


func _on_title_dismissed() -> void:
	GameEventBus.raise(UiIntentsScript.RETURN_MAIN_MENU_PRESSED)
