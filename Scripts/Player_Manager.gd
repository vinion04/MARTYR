# ---------- player_manager.gd ----------
# used to hold player health, curses/modifiers, and a win/loss check
extends Node
class_name PlayerManager

signal died
signal damaged
signal healed

# ----- VARIABLES -----
# set max player hp
@export var max_hp: int = 50
var hp: int = 50
@onready var player_hud_ref = $"../HUDLayer/PlayerHUD"


func _ready() -> void:
	damaged.connect(player_hud_ref.show_player_damage)
	healed.connect(player_hud_ref.show_player_heal)
	
# function to set player hp, clamping at max
func set_hp(value: int):
	hp = clampi(value, 0, max_hp)
	player_hud_ref.update_player_display_health(hp)
	# if player health is < 0, let game know
	if hp<= 0:
		died.emit()

# decrements player health
func take_damage(damage):
	damaged.emit()
	set_hp(hp - damage)
	
# increments player health
func get_heals(heal_amount):
	healed.emit()
	set_hp(hp + heal_amount)
