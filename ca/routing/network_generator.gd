extends RefCounted

const LEVEL = preload("res://routing/routing_level.gd")

static func generate_level() -> LEVEL:
	var level := LEVEL.new()
	var hops := randi_range(3, 4)

	var destination := "10.0.1.%d" % randi_range(2, 254)
	var other_destination := "10.0.2.%d" % randi_range(2, 254)

	var routers: Array[String] = []
	var tables: Dictionary = {}
	var used_addresses: Array[String] = []
	
	# Generate the routers
	for i in range(hops):
		routers.append(random_router(used_addresses))

	# Generate the routing tables
	for i in range(hops):
		var next_hop: String

		if i == hops - 1:
			next_hop = destination
		else:
			next_hop = routers[i + 1]

		var wrong_hop := random_router(used_addresses)

		tables[routers[i]] = {
		destination: next_hop,
		other_destination: wrong_hop}

# Configure the new level
	level.title = "Random Routing Level"
	level.intro = "Deliver the packet to its destination."
	level.start_router = routers[0]
	level.destinations = [destination]
	level.routing_tables = tables
	level.guided_first_packet = false

	return level


static func random_router(used: Array[String]) -> String:
	var address := "10.0.0.%d" % randi_range(2, 254)

	while address in used:
		address = "10.0.0.%d" % randi_range(2, 254)

	used.append(address)

	return "Router " + address
