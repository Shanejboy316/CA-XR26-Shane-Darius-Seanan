extends RefCounted

const LEVEL = preload("res://routing/routing_level.gd")

static func generate_level() -> LEVEL:
	var level := LEVEL.new()
	var hops := randi_range(3, 4)

	var used_addresses: Array[String] = []
	var destination := random_ip(used_addresses)
	var other_destination := random_ip(used_addresses)
	var routers: Array[String] = []
	var tables: Dictionary = {}

	for i in range(hops):
		routers.append("Router " + random_ip(used_addresses))

	for i in range(hops):
		var next_hop := destination
		var wrong_hop := other_destination
		if i < hops - 1:
			next_hop = routers[i + 1]
			wrong_hop = "Router " + random_ip(used_addresses)

		if randi_range(0, 1) == 0:
			tables[routers[i]] = {destination: next_hop, other_destination: wrong_hop}
		else:
			tables[routers[i]] = {other_destination: wrong_hop, destination: next_hop}

	level.title = "Random Routing Level"
	level.intro = "Deliver the packet to its destination."
	level.start_router = routers[0]
	level.destinations = [destination]
	level.routing_tables = tables
	level.guided_first_packet = false

	return level


static func random_ip(used: Array[String]) -> String:
	var address := "10.0.0.%d" % randi_range(2, 254)

	while address in used:
		address = "10.0.0.%d" % randi_range(2, 254)

	used.append(address)

	return address
