extends RefCounted

const RouterA = preload("res://routing/router_a.gd")
const AddressGroup = preload("res://routing/address_group.gd")

# An IP in the next-hop column means the PC is directly connected.
const TABLES: Dictionary = {
	"Router A": RouterA.ROUTES,
	"Router B": {"10.0.0.20": "10.0.0.20", "10.0.0.24–31": "Router A"},
	"Router C": {"10.0.0.16–23": "Router A", "10.0.0.30": "10.0.0.30"},
}


static func table_for(router: String, tables: Dictionary = TABLES) -> Dictionary:
	var table = tables.get(router, {})
	return table if table is Dictionary else {}


static func next_hop_for(current_router: String, destination_ip: String, tables: Dictionary = TABLES) -> String:
	var table := table_for(current_router, tables)
	var entry := AddressGroup.matching_entry(table, destination_ip)
	if entry.is_empty():
		return ""
	var hop = table[entry]
	return hop if hop is String else ""


static func is_correct_hop(
	current_router: String,
	destination_ip: String,
	chosen_hop: String,
	tables: Dictionary = TABLES
) -> bool:
	return chosen_hop != "" and chosen_hop == next_hop_for(current_router, destination_ip, tables)
