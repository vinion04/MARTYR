# ----- player_hud.gd -----
extends Panel
class_name PlayerHUD

# ----- VARIABLES -----
# text labels
@onready var p_hp_label: RichTextLabel = $PlayerHealth
@onready var v_hp_label: RichTextLabel = $VampireHealth


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_player_display_health($"../../PlayerManager".hp)
	update_vampire_display_health($"../../VampireManager".hp)
	
func update_player_display_health(hp):
	p_hp_label.text = "Player HP: " + str(hp)
	
func update_vampire_display_health(hp):
	v_hp_label.text = "Vampire HP: " + str(hp)
	
func show_player_damage():
	# flash health text red
	p_hp_label.modulate = Color(1, 0.3, 0.3)
	var flash = create_tween()
	flash.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flash.tween_property(p_hp_label, "modulate", Color.WHITE, 0.5)

func show_player_heal():
	# flash health text red
	p_hp_label.modulate = Color(0.169, 0.675, 0.231, 1.0)
	var flash = create_tween()
	flash.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flash.tween_property(p_hp_label, "modulate", Color.WHITE, 0.5)
	
func show_vampire_damage():
	# flash health text red
	v_hp_label.modulate = Color(1, 0.3, 0.3)
	var flash = create_tween()
	flash.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	flash.tween_property(v_hp_label, "modulate", Color.WHITE, 0.5)
