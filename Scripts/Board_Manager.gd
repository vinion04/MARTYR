# # ---------- board_manager.gd ----------
# used to keep track of the board, card placing, removing, and checking
extends Node

# ----- VARIABLES -----
@export var player_slots: Array[CardSlot] = []
@export var vampire_slots: Array[CardSlot] = []
# store card slots
var board := {}
# player hand ref for card placement
var player_hand_ref

# ----- CONSTANTS -----
# card move speed
const DEFAULT_CARD_MOVE_SPEED = 0.3

func _ready() -> void:
	# set player_hand_ref
	player_hand_ref = $"../PlayerHand"

# can player play in slot check
func can_player_place(slot: CardSlot) -> bool:
	# is this slot's owner the player and is it open ?
	return slot.slot_owner == CardSlot.Owner.PLAYER and is_open(slot)

# does this slot have a card in it ?
func is_open(slot: CardSlot):
	# returns true if open
	return not board.has(slot)
	
# places a card in specified slot
func place_card(card, slot: CardSlot):
	# just now the slot is stored in board
	# stores the card in the slot
	board[slot] = card
	# card now knows what slot it holds
	card.current_slot = slot
	var tween = get_tree().create_tween()
	tween.tween_property(card, "global_position", slot.global_position, DEFAULT_CARD_MOVE_SPEED)

# removes card from current slot
func remove_card(slot: CardSlot):
	# get card from board slot
	var card = board.get(slot)
	if card:
		# card no longer thinks its in the slot
		card.current_slot = null
	# clears the slot from the board
	board.erase(slot)
	
# used to get the card within a slot
func get_card_in(slot: CardSlot):
	return board.get(slot)
	
# return all slots as a Dictionary (for snapshot)
func get_all_cards_in_slots():
	var active_slots_data: Array = []
	for slot in player_slots:
		var card = get_card_in(slot)
		if card:
			active_slots_data.append({"card": card, "slot": slot, "owner": "player"})
	for slot in vampire_slots:
		var card = get_card_in(slot)
		if card:
			active_slots_data.append({"card": card, "slot": slot, "owner": "vampire"})
	return active_slots_data
	
# return player slots
func get_player_cards():
	var cards: Array = []
	var card
	for slot in player_slots:
		card = get_card_in(slot)
		if card:
			cards.append(card)
	return cards
	
# can the wooden stake be placed in this lane (helper function)
func can_stake(slot: CardSlot) -> bool:
	var lane = player_slots.find(slot)
	# must be a player slot (not -1)
	# lane must be open on vampire's side
	return lane != -1 and is_open(vampire_slots[lane])
	
func destroy_card_in(slot: CardSlot):
	# if there is an old card in slot, remove it
	var old = board.get(slot)
	if old:
		remove_card(slot)
		old.queue_free()
