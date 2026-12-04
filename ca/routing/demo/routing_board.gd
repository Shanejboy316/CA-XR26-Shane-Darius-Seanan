extends Panel

signal board_updated

enum Screen {START, SETTINGS, LEVEL}

const SESSION = preload("res://routing/routing_session.gd")
const NETWORK = preload("res://routing/routing_network.gd")
const SETTINGS_PATH := "user://routing_settings.cfg"

@export var show_choices := true
@export var light_theme: Theme

var session := SESSION.new()
var choices: Array[String] = []
var screen := Screen.START
var light_mode := false

@onready var dark_theme: Theme = theme


func _ready() -> void:
	%LeftChoice.pressed.connect(choose_target.bind(0))
	%RightChoice.pressed.connect(choose_target.bind(1))
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		var saved_mode = settings.get_value("display", "light_mode", false)
		if saved_mode is bool:
			light_mode = saved_mode
	_apply_theme()
	_show_start()


func get_target_text(index: int) -> String:
	return %LeftChoice.text if index == 0 else %RightChoice.text


func has_active_packet() -> bool:
	return screen == Screen.LEVEL and not session.packet.is_delivered()


func is_correct_target(index: int) -> bool:
	if not has_active_packet():
		return false
	var packet = session.packet
	return NETWORK.is_correct_hop(packet.current_device, packet.destination_ip, choices[index])


func choose_target(index: int) -> void:
	if get_target_text(index).is_empty():
		return

	match screen:
		Screen.START:
			if index == 0:
				_start_level()
			else:
				_show_settings()
		Screen.SETTINGS:
			if index == 0:
				_toggle_theme()
			else:
				_show_start()
		Screen.LEVEL:
			_choose_in_level(index)


func _show_start() -> void:
	screen = Screen.START
	_show_menu("Packet Routing XR",
		"Level 1: Deliver two packets\n\nFollow the hints on the first packet. Then try the next one on your own.\n\nOpen Settings for a quick example and the controls.",
		"Start Level 1", "Settings")


func _show_settings() -> void:
	screen = Screen.SETTINGS
	var current_theme := "Light" if light_mode else "Dark"
	var switch_text := "Switch to Dark" if light_mode else "Switch to Light"
	var help := "\n\nHow to play\nFind the packet's destination IP in the routing table. If that row points to Router B, choose B.\n\nClick the box on a laptop. On Quest, aim at it and pull the trigger."
	_show_menu("Settings", "Theme: " + current_theme + help, switch_text, "Back")


func _show_menu(title: String, description: String, left: String, right: String) -> void:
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
	var settings := ConfigFile.new()
	settings.set_value("display", "light_mode", light_mode)
	if settings.save(SETTINGS_PATH) != OK:
		push_warning("Could not save the selected theme.")
	_show_settings()


func _apply_theme() -> void:
	theme = light_theme if light_mode else dark_theme


func _start_level() -> void:
	screen = Screen.LEVEL
	session = SESSION.new()
	_show_packet("")


func _choose_in_level(index: int) -> void:
	if not session.packet.is_delivered():
		_show_packet(session.choose_next_hop(choices[index]))
	elif session.is_finished():
		if index == 0:
			_start_level()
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
	%Round.text = "Level 1 · Guided packet (1/2)" if session.guided else "Level 1 · Your turn (2/2)"
	if session.is_finished():
		%Round.text = "Level 1 complete"
	%Score.text = "Points  %d/4" % session.score
	%Current.text = _device_name(packet.current_device)
	%Destination.text = packet.destination_ip

	var delivered: bool = packet.is_delivered()
	%Hint.text = session.get_hint()
	%Hint.visible = not %Hint.text.is_empty()
	if delivered:
		feedback += "\nRoute: " + " → ".join(packet.route)
	%Feedback.text = feedback
	%Feedback.visible = not feedback.is_empty()

	%TableSection.visible = not delivered
	if session.is_finished():
		_set_options("Play again", "Main menu")
	elif delivered:
		_set_options("Next packet")
	else:
		_show_table(packet.current_device)
		_set_options(_device_name(choices[0]), _device_name(choices[1]))


func _show_table(router: String) -> void:
	var table: Dictionary = NETWORK.TABLES[router]
	var rows := PackedStringArray()
	choices.clear()
	for ip in table:
		var next_hop: String = table[ip]
		rows.append("%s  →  %s" % [ip, _device_name(next_hop)])
		if not choices.has(next_hop):
			choices.append(next_hop)
	%Table.text = "\n".join(rows)


func _set_options(left: String, right: String = "") -> void:
	%LeftChoice.text = left
	%RightChoice.text = right
	%RightChoice.visible = not right.is_empty()
	%Choices.visible = show_choices
	board_updated.emit()


func _device_name(device: String) -> String:
	if device.is_valid_ip_address():
		return "PC " + device
	return device
