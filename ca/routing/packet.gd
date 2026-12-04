extends RefCounted

const Network = preload("res://routing/routing_network.gd")

var current_device: String
var destination_ip: String
var route: Array[String] = []
var _tables: Dictionary


func _init(ip: String, start_router: String = "Router A", tables: Dictionary = Network.TABLES) -> void:
	current_device = start_router
	destination_ip = ip
	_tables = tables
	route.append(current_device)


func get_next_hop() -> String:
	return Network.next_hop_for(current_device, destination_ip, _tables)


func can_forward_to(chosen_hop: String) -> bool:
	return not is_delivered() and Network.is_correct_hop(current_device, destination_ip, chosen_hop, _tables)


func try_forward(chosen_hop: String) -> bool:
	if not can_forward_to(chosen_hop):
		return false
	current_device = chosen_hop
	route.append(current_device)
	return true


func is_delivered() -> bool:
	return current_device == destination_ip and destination_ip.is_valid_ip_address()
