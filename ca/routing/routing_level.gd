extends Resource

const Network = preload("res://routing/routing_network.gd")
const Packet = preload("res://routing/packet.gd")
const AddressGroup = preload("res://routing/address_group.gd")

@export var title: String
@export_multiline var intro: String
@export var start_router := "Router A"
@export var destinations: Array[String] = []
@export var guided_first_packet := true
@export var routing_tables: Dictionary = Network.TABLES.duplicate(true)


func table_for(router: String) -> Dictionary:
	return Network.table_for(router, routing_tables)


func choices_for(router: String) -> Array[String]:
	var choices: Array[String] = []
	var table := table_for(router)
	for ip in table:
		if not ip is String or not (ip.is_valid_ip_address() or AddressGroup.is_group(ip)):
			return []
		var hop = table[ip]
		if not hop is String or hop.strip_edges().is_empty():
			return []
		if hop not in choices:
			choices.append(hop)
	return choices


func max_points() -> int:
	if start_router.strip_edges().is_empty() or start_router.is_valid_ip_address():
		return 0
	var points := 0
	for ip in destinations:
		if not ip.is_valid_ip_address():
			return 0
		var packet := Packet.new(ip, start_router, routing_tables)
		while not packet.is_delivered():
			var choices := choices_for(packet.current_device)
			if choices.is_empty() or choices.size() > 2:
				return 0
			var hop := packet.get_next_hop()
			# A PC is the end of a route. Revisiting a router would loop forever.
			if hop.is_valid_ip_address() and hop != ip:
				return 0
			if hop in packet.route or not packet.try_forward(hop):
				return 0
			points += 1
	return points
