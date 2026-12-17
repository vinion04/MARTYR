# # ---------- card.gd ----------
# handles card movement
extends Node2D

# ----- VARIABLES -----
var starting_position
var data: CardData
var item_sprite: Sprite2D
var current_slot = null
# store current card health
var current_health
# to see if the card can be pulled back into hand or not
var has_fought: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# set scale
	self.scale = Vector2(4, 4)
	# get sprite2d
	item_sprite = get_node("ItemImage")

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
# used to set card data
func setup(card_data: CardData):
	data = card_data
	# stores card health from card_data
	current_health = data.health
	# set attack and health amounts
	if data.attack == 0:
		$Attack.text = "0"
	else: 
		$Attack.text = str(data.attack)
	if data.health == 0:
		$Health.text = "0"
	else: 
		$Health.text = str(data.health)
	if data.self_heal > 0:
		$Health.text = str(data.self_heal)
		$Health.modulate = Color.WEB_GREEN
	$Desc.text = CardData.CardArchetype.keys()[data.category].capitalize()
	# set corresponding image
	item_sprite.texture = data.art
	
# for reloading the card with saved health amount (not base health)
func restore_health(value: int):
	if data.self_heal > 0:
		$Health.text = str(data.self_heal)
	else:
		$Health.text = str(current_health)

# used for card to take damage
func take_damage(amount):
	# take damage and update health on card, clamp at zero
	current_health = max(current_health - amount, 0)
	$Health.text = str(current_health)
	
# CARD ANIMATIONS FOR COMBAT (using tween)

# card lunges to lane it is attacking
func lunge_to(target_pos: Vector2):
	z_index = 10	# position above other cards
	var tween = create_tween()
	tween.tween_property(self, "global_position", 
		global_position.lerp(target_pos, 0.5), 0.12).set_ease(Tween.EASE_IN)
	await tween.finished
	
# card slides back to slot
func return_home():
	var home = current_slot.global_position if current_slot else global_position
	var tween = create_tween()
	tween.tween_property(self, "global_position", home, 0.15).set_ease(Tween.EASE_OUT)
	await tween.finished
	z_index = 1
	
# card flashes red and shakes when hit
func play_hit():
	var start = global_position
	modulate = Color(1, 0.35, 0.35)
	var tween = create_tween()
	for i in 3:
		tween.tween_property(self, "global_position", start + Vector2(6, 0), 0.04)
		tween.tween_property(self, "global_position", start - Vector2(6, 0), 0.04)
	tween.tween_property(self, "global_position", start, 0.04)
	tween.parallel().tween_property(self, "modulate", Color.WHITE, 0.3)
	await tween.finished
		
