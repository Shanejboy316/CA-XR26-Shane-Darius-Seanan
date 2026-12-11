extends RefCounted

const AddressGroup = preload("res://routing/address_group.gd")

const ROUTES: Dictionary = {
	"10.0.0.16–23": "Router B",
	"10.0.0.24–31": "Router C",
}


static func next_hop_for(destination_ip: String) -> String:
	return ROUTES.get(AddressGroup.matching_entry(ROUTES, destination_ip), "")
