extends RefCounted

const PACKET = preload("res://routing/packet.gd")
const LEVEL = preload("res://routing/routing_level.gd")
const LEVEL_ONE = preload("res://routing/levels/level_1.tres")
const AddressGroup = preload("res://routing/address_group.gd")

var level: LEVEL
var packet: PACKET
var packet_index := 0
var guided: bool
var score := 0


func _init(selected_level: LEVEL = LEVEL_ONE) -> void:
	level = selected_level
	_start_packet()


func _start_packet() -> void:
	var ip := ""
	if packet_index < level.destinations.size():
		ip = level.destinations[packet_index]
	packet = PACKET.new(ip, level.start_router, level.routing_tables)
	guided = level.guided_first_packet and packet_index == 0


func get_table() -> Dictionary:
	if packet.is_delivered():
		return {}
	return level.table_for(packet.current_device)


func get_choices() -> Array[String]:
	if packet.is_delivered():
		return []
	return level.choices_for(packet.current_device)


func get_hint() -> String:
	if guided and not packet.is_delivered():
		return _explain_route()
	return ""


func choose_next_hop(chosen_hop: String) -> String:
	if packet.is_delivered():
		return "This packet has already arrived."

	if not packet.try_forward(chosen_hop):
		if guided:
			return "Try again."
		return _explain_route() + " Try again."

	score += 1
	if packet.is_delivered():
		return "Delivered to PC %s." % packet.destination_ip
	return "Forwarded to %s." % packet.current_device


func start_next_packet() -> bool:
	if not packet.is_delivered() or is_finished():
		return false

	packet_index += 1
	_start_packet()
	return true


func is_finished() -> bool:
	return packet.is_delivered() and packet_index == level.destinations.size() - 1


func _explain_route() -> String:
	var next_hop := packet.get_next_hop()
	if next_hop.is_empty():
		return "%s has no route for %s." % [packet.current_device, packet.destination_ip]
	if next_hop == packet.destination_ip:
		return "PC %s is directly connected. Choose it to deliver the packet." % next_hop
	var entry := AddressGroup.matching_entry(get_table(), packet.destination_ip)
	if entry != packet.destination_ip:
		return "%s is in %s. Send it to %s." % [packet.destination_ip, entry, next_hop]
	return "Find %s in the table. The arrow points to %s." % [packet.destination_ip, next_hop]
