extends Panel

signal board_updated
signal life_lost

enum Screen {START, SETTINGS, LEVEL, GAME_OVER}

const SESSION = preload("res://routing/routing_session.gd")
const LEVEL = preload("res://routing/routing_level.gd")
const LEVEL_ONE = preload("res://routing/levels/level_1.tres")
const SETTINGS_PATH := "user://routing_settings.cfg"
const GENERATOR = preload("res://routing/network_generator.gd")

@export var show_choices := true
@export var light_theme: Theme
@export var levels: Array[LEVEL] = [LEVEL_ONE]

var session := SESSION.new()
var choices: Array[String] = []
var last_table := {}
var max_points := 0
var screen := Screen.START
var light_mode := false
const MAX_LIVES := 3
var lives := MAX_LIVES
var round_number := 0
var previous_score := 0
var timed_round: bool:
	get:
		return round_number > 0

@onready var dark_theme: Theme = theme


func _ready() -> void:
	%LeftChoice.pressed.connect(choose_target.bind(0))
	%RightChoice.pressed.connect(choose_target.bind(1))
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		var saved_mode = settings.get_value("display", "light_mode", false)
		if saved_mode is bool:
			light_mode = saved_mode
		%Volume.value = settings.get_value("audio", "volume", 50)
	%Volume.value_changed.connect(_change_volume)
	_apply_theme()
	_show_start()


func get_target_text(index: int) -> String:
	return %LeftChoice.text if index == 0 else %RightChoice.text


func has_active_packet() -> bool:
	return screen == Screen.LEVEL and not session.packet.is_delivered()


func is_pc_target(index: int) -> bool:
	return has_active_packet() and index >= 0 and index < choices.size() and choices[index].is_valid_ip_address()


func is_correct_target(index: int) -> bool:
	if not has_active_packet():
		return false
	return session.packet.can_forward_to(choices[index])


func choose_target(index: int) -> void:
	if get_target_text(index).is_empty():
		return

	match screen:
		Screen.START:
			if index == 0:
				_start_level(0)
			else:
				_show_settings()
		Screen.SETTINGS:
			if index == 0:
				_toggle_theme()
			else:
				_show_start()
		Screen.LEVEL:
			_choose_in_level(index)
		Screen.GAME_OVER:
			if index == 0:
				round_number = 0
				_start_random_level()
			else:
				_show_start()


func _show_start(message: String = "") -> void:
	screen = Screen.START
	if levels.is_empty() or levels[0] == null:
		_show_menu("Packet Routing XR", "Add a level in the Routing Board inspector.", "", "Settings")
		return
	var description := levels[0].intro
	if not message.is_empty():
		description += "\n\n" + message
	_show_menu("Packet Routing XR", description, "Start " + levels[0].title, "Settings")


func _show_settings() -> void:
	screen = Screen.SETTINGS
	var switch_text := "Switch to Dark" if light_mode else "Switch to Light"
	var help := "On a laptop, click the router or PC."
	help += "\n\nControllers: grip to grab the wand, trigger to select."
	help += "\n\nHands: pinch for menus. Make a fist near the wand to grab it. To drop it, point at the floor and hold your hand open."
	help += "\n\nAim until the laser turns green. Flick your wrist down to cast, or pinch with your free hand."
	_show_menu("Settings", help, switch_text, "Back")


func _show_menu(title: String, description: String, left: String, right: String) -> void:
	%Music.visible = screen == Screen.SETTINGS
	%VolumeLabel.text = "Music  %d%%" % %Volume.value
	%MenuSection.show()
	%MenuTitle.text = title
	%MenuBody.text = description
	%Status.hide()
	%Packet.hide()
	%TableSection.hide()
	%Hint.hide()
	%Feedback.hide()
	_set_options(left, right)


func _toggle_theme() -> void:
	light_mode = not light_mode
	_apply_theme()
	_save_settings()
	_show_settings()


func _change_volume(value: float) -> void:
	%VolumeLabel.text = "Music  %d%%" % value
	_save_settings()
	board_updated.emit()


func _save_settings() -> void:
	var settings := ConfigFile.new()
	settings.set_value("audio", "volume", %Volume.value)
	settings.set_value("display", "light_mode", light_mode)
	if settings.save(SETTINGS_PATH) != OK:
		push_warning("Could not save settings.")


func _apply_theme() -> void:
	theme = light_theme if light_mode else dark_theme


func _start_level(index: int) -> void:
	var level := levels[index]
	var points := 0 if level == null else level.max_points()
	if points == 0:
		_show_start("Check the starting router, routing tables and destinations for this level.")
		return

	round_number = 0
	previous_score = 0
	max_points = points
	screen = Screen.LEVEL
	session = SESSION.new(level)
	lives = MAX_LIVES
	_show_packet("")


func _choose_in_level(index: int) -> void:
	if not session.packet.is_delivered():
		var wrong_hop := timed_round and not is_correct_target(index)
		var feedback := session.choose_next_hop(choices[index])
		if wrong_hop:
			_lose_life(feedback)
		else:
			_show_packet(feedback)

	elif session.is_finished():
		if index == 0:
			_start_random_level()
		else:
			_show_start()

	else:
		session.start_next_packet()
		_show_packet("")


func _show_packet(feedback: String) -> void:
	var packet = session.packet
	%MenuSection.hide()
	%Status.show()
	%Packet.show()
	%Score.text = "Hops: %d/%d" % [session.score, max_points]
	if timed_round:
		%Round.text = "Round %d" % round_number
		%Score.text += " | Lives: %d/%d | Score: %d" % [lives, MAX_LIVES, total_score()]
		if session.is_finished():
			%Round.text += " complete"
	else:
		var title := "Guided packet" if session.guided else "Your turn"
		%Round.text = "%s (%d/%d)" % [title, session.packet_index + 1, session.level.destinations.size()]
		if session.is_finished():
			%Round.text = "Tutorial complete"
	%Time.visible = timed_round and has_active_packet()

	%Current.text = _device_name(packet.current_device)
	%Destination.text = packet.destination_ip

	var delivered: bool = packet.is_delivered()
	%Hint.text = session.get_hint()
	%Hint.visible = not %Hint.text.is_empty()
	if delivered:
		feedback += "\nRoute: " + " → ".join(packet.route)
		if session.is_finished() and not timed_round:
			feedback += "\n\nYou get 12 seconds per hop and 3 lives each round. A correct hop earns a point. A wrong hop or a timeout costs a life."
			feedback += "\n\nLater rounds have longer routes and bigger tables."
	%Feedback.text = feedback
	%Feedback.visible = not feedback.is_empty()

	%TableSection.visible = not delivered
	if session.is_finished():
		_set_options("Next round" if timed_round else "Start round", "Main menu")
	elif delivered:
		_set_options("Next packet")
	else:
		_show_table()
		var right := _device_name(choices[1]) if choices.size() > 1 else ""
		_set_options(_device_name(choices[0]), right)


func _show_table() -> void:
	var table: Dictionary = session.get_table()
	var rows := PackedStringArray()
	for ip in table:
		rows.append("%s  →  %s" % [ip, _device_name(table[ip])])
	%Table.text = "\n".join(rows)
	if table != last_table:
		last_table = table
		choices = session.get_choices()
		choices.shuffle()

func _set_options(left: String, right: String = "") -> void:
	%LeftChoice.text = left
	%RightChoice.text = right
	%LeftChoice.visible = not left.is_empty()
	%RightChoice.visible = not right.is_empty()
	%Choices.visible = show_choices
	board_updated.emit()


func _device_name(device: String) -> String:
	if device.is_valid_ip_address():
		return "PC " + device
	return device

func total_score() -> int:
	return previous_score + session.score if timed_round else 0


func _start_random_level() -> void:
	previous_score = total_score()
	round_number += 1
	var level := GENERATOR.generate_level(round_number)
	max_points = level.max_points()
	screen = Screen.LEVEL
	session = SESSION.new(level)
	lives = MAX_LIVES

	_show_packet("")

func router_timeout() -> void:
	if timed_round and has_active_packet():
		_lose_life("Time ran out. Try again.")


func _lose_life(feedback: String) -> void:
	lives -= 1
	life_lost.emit()

	if lives <= 0:
		screen = Screen.GAME_OVER
		var result := feedback.trim_suffix(" Try again.")
		result += "\n\nRounds completed: %d\nFinal score: %d" % [round_number - 1, total_score()]
		result += "\n\nPlay again to start from round 1."
		_show_menu("Game Over", result, "Play again", "Main menu")
	else:
		_show_packet("You lost a life. " + feedback)
