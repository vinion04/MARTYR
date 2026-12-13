# ---------- save_manager.gd ----------
# save, load, and delete game state
# Claude AI helped with formatting what I should have in my tables
extends Node

# ----- CONSTANTS -----
# secret that gets mixed into the fingerprint 
const SECRET := "HSKDf9we9siudy923kjsvSAdhkj92387hdsKAJSD"

# ----- VARIABLES
# this holds the database connection
var database: SQLite
# store snapshot to survive scene change and load correctly
var pending_snapshot: Dictionary = {}

func _ready() -> void:
	# create a database and open it
	database = SQLite.new()
	database.path = "user://martyr_save"
	# check if the database can be opened
	if not database.open_db():
		push_error("SaveManager: could not open DB: " + database.error_message)
		return
	create_tables()
	
# create tables needed to save game
func create_tables():
	# create a game state table to save game specifics (health)
	database.create_table("game_state", {
		"id": {"data_type": "int", "primary_key": true, "not_null": true},
		"player_hp": {"data_type": "int", "not_null": true},
		"vampire_hp": {"data_type": "int", "not_null": true},
		"player_drawn": {"data_type": "int", "not_null": true},
		"signature": {"data_type": "text", "not_null": true}
	})
	# create a cards table to keep track of what cards are on the board and their health
	database.create_table("cards", {
		"id": {"data_type": "int", "primary_key": true, "auto_increment": true, "not_null": true},
		"owner": {"data_type": "text", "not_null": true},       # "player" or "vampire"
		"zone": {"data_type": "text", "not_null": true},        # "deck", "hand", or "slot"
		"position": {"data_type": "int", "not_null": true},     # order within deck or hand (0 = top/leftmost)
		"slot_index": {"data_type": "int", "not_null": true},   # which board slot, or -1 if not on the board
		"card_id": {"data_type": "text", "not_null": true},     # which card definition this is
		"current_health": {"data_type": "int", "not_null": true},
		"has_fought": {"data_type": "int", "not_null": true}
	})

# save the current game state
func save_game(snapshot):
	# implement all or nothing so there are no half saves if a crash happens (using a transaction)
	# delete data from game_state and cards to save new data
	database.query("BEGIN TRANSACTION;")
	database.query("DELETE FROM game_state;")
	database.query("DELETE FROM cards;")
	# insert game state data
	database.insert_row("game_state", {
		"id": 1,
		"player_hp": snapshot.player_hp,
		"vampire_hp": snapshot.vampire_hp,
		"player_drawn": snapshot.player_drawn,
		"signature": make_signature(snapshot)
	})
	# loops over every card in snapshot and writes one row for each
	for card in snapshot.cards:
		database.insert_row("cards", {
			"owner": card.owner, "zone": card.zone, "position": card.position, "slot_index": card.slot_index,
			"card_id": card.card_id, "current_health": card.current_health, "has_fought": int(card.get("has_fought", 0))})
	var ok := database.query("COMMIT;")
	# if it didn't work
	if not ok:
		database.query("ROLLBACK;")
		push_error("SaveManager: save failed: " + database.error_message)
	return ok
	
# check if save exists
func has_save():
	database.query("SELECT id FROM game_state WHERE id = 1;")
	return database.query_result.size() > 0
	
# load existing save data
func load_game():
	# check if there is a save
	if not has_save():
		return{}
	database.query("SELECT * FROM game_state WHERE id = 1;")
	# grab the game state data
	var data: Dictionary = database.query_result[0]
	# create the snapshot of the loaded data
	var snapshot := {
		"player_hp": data.player_hp,
		"vampire_hp": data.vampire_hp,
		"player_drawn": data.player_drawn,
		"cards": []
	}
	# fetches every card row sorted by zone and then 
	# position so the deck and hand come bakc in their saved order
	database.query("SELECT * FROM cards ORDER BY zone, position;")
	snapshot.cards = database.query_result
	# check if the signature created from loaded snapshot
	#  is the same as the signature that was stored
	if make_signature(snapshot) != str(data.signature):
		push_warning("Save file was changed, not loading it")
		return {}
	return snapshot
	
# for use on continue game button
func continue_game():
	var snapshot = load_game()
	# if there is no game save to load
	if snapshot.is_empty():
		return
	# store the snapshot so GameManager._read() can find the data waiting
	pending_snapshot = snapshot
	# change scene to main
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
	
# for use on new game button
func new_game():
	# clears the holding spot
	pending_snapshot = {}
	get_tree().change_scene_to_file("res://Scenes/main.tscn")
	
# deletes the save
func delete_save():
	database.query("DELETE FROM game_state;")
	database.query("DELETE FROM cards;")
	
# this integrity check was assisted with Claude AI,
# i used AI to help me understand how to build the skeleton of the function
# and edit to work with my own project

# takes in the snapshot, and gives back a string
func make_signature(s: Dictionary) -> String:
	var lines: Array = []
	# loops through every card and makes one card into a line of text
	for c in s.cards:
		lines.append("%s,%s,%d,%d,%s,%d,%d" % [c.owner, c.zone, int(c.position),
		int(c.slot_index), c.card_id, int(c.current_health), int(c.get("has_fought", 0))])
	lines.sort()
	# builds one long string of everything else in the save
	var text = "%d|%d|%d|%s" % [int(s.player_hp), int(s.vampire_hp), int(s.player_drawn), "|".join(lines)]
	# puts the secret at the front of the text, then uses a hash
	return (SECRET + text).sha256_text()
