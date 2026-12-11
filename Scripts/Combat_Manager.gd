# # ---------- combat_manager.gd ----------
# used to deal combat damage to cards and player/vampire lord base health
extends Node

# ----- CONSTANTS -----
const LANE_DELAY = .5

# ----- VARIABLES -----
# board manager reference to pull slot info
var board_manager_ref

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# set ref
	board_manager_ref = $"../BoardManager"

# used to resolve combat in sections (player then vampire)
func resolve_all_lanes():
	await player_attack_phase()
	await vampire_attack_phase()

# player goes first, cards hit across from them
func player_attack_phase():
	for lane in board_manager_ref.player_slots.size():
		# get the cards from the lane
		var p_card = board_manager_ref.get_card_in(board_manager_ref.player_slots[lane])
		var v_card = board_manager_ref.get_card_in(board_manager_ref.vampire_slots[lane])
		# if there's no player card, move on
		if p_card == null:
			continue
			
		# if this card is a wooden stake card being played, win!
		if p_card.data.effect_type == CardData.EffectType.STAKE:
			await p_card.lunge_to(board_manager_ref.vampire_slots[lane].global_position)
			$"../VampireManager".set_hp(0)   # instant kill vampire wins the game
			return
			
		# store the heal if present, and destory after use
		if p_card.data.self_heal > 0:
			$"../PlayerManager".get_heals(p_card.data.self_heal)
			remove_if_dead(p_card)
			await get_tree().create_timer(LANE_DELAY, false).timeout
			continue
		
		# cards that don't attack have nothing to do
		var dmg = get_attack(p_card)
		if dmg <= 0:
			continue
			
		# lunge at the lane
		await p_card.lunge_to(board_manager_ref.vampire_slots[lane].global_position)
		await p_card.return_home()
		
		# cost of using this card
		var self_dmg = get_self_dmg(p_card)
		if self_dmg > 0:
			$"../PlayerManager".take_damage(self_dmg)
			
		# hit the thrall or lane if open
		if v_card:
			v_card.take_damage(dmg)
			await v_card.play_hit()
			remove_if_dead(v_card)
		else:
			$"../VampireManager".take_damage(dmg)
			
		# one use cards are spent after attacking
		remove_if_dead(p_card)
		await get_tree().create_timer(LANE_DELAY, false).timeout

# vampire goes second, thralls that survive hit back
func vampire_attack_phase():
	for lane in board_manager_ref.vampire_slots.size():
		# get the cards from the lane
		var p_card = board_manager_ref.get_card_in(board_manager_ref.player_slots[lane])
		var v_card = board_manager_ref.get_card_in(board_manager_ref.vampire_slots[lane])
		# if there's no vamp card, move on
		if v_card == null:
			continue
			
		# store the damage of the vamp card
		var dmg = get_attack(v_card)
		var target_pos = board_manager_ref.player_slots[lane].global_position
		await v_card.lunge_to(target_pos)
		v_card.return_home() 
		
		# if there is a player card, take damage
		if p_card:
			p_card.take_damage(dmg)
			await p_card.play_hit()
			# debug
			print("lane ", lane, ": thrall card hits player for ", dmg)
			# remove player card if dead
			remove_if_dead(p_card)
		else:
			$"../PlayerManager".take_damage(dmg)
		# pause before next action
		await get_tree().create_timer(LANE_DELAY, false).timeout
		

# gets attack value from card
func get_attack(card):
	# if the card is a player 'damage' card or thrall, return attack amount
	if card.data.effect_type == CardData.EffectType.DAMAGE or card.data.category == CardData.CardArchetype.THRALL:
		return card.data.attack
	# else, no damage
	return 0
	
# gets self damage value from card
func get_self_dmg(card):
	# if the card is a player 'damage' card, return attack amount
	if card.data.effect_type == CardData.EffectType.DAMAGE:
		return card.data.self_damage
	# else, no damage
	return 0
	
# removes a card if health < 0
func remove_if_dead(card):
	if card.current_health <= 0:
		board_manager_ref.remove_card(card.current_slot)
		# deletes card node from game
		card.queue_free()
