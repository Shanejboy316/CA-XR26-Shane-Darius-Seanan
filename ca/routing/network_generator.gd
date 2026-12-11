extends RefCounted

const LEVEL = preload("res://routing/routing_level.gd")

static func generate_level(round_number: int) -> LEVEL:
	var level := LEVEL.new()
	var hops: int
	var rows: int
	if round_number <= 3:
		hops = randi_range(3, 4)
		rows = 2
	elif round_number <= 6:
		hops = randi_range(4, 5)
		rows = 3
	elif round_number <= 9:
		hops = randi_range(5, 6)
		rows = 4
	else:
		hops = randi_range(6, 8)
		rows = randi_range(4, 6)

	var used_addresses: Array[String] = []
	var destination := random_ip(used_addresses)
	var other_destination := random_ip(used_addresses)
	var tables: Dictionary = {}

	# Start at the two PCs and work back towards the first router.
	var router := "Router " + random_ip(used_addresses)
	var table := {destination: destination, other_destination: other_destination}
	tables[router] = shuffle_rows(table)

	for i in range(hops - 1):
		var next_hop := router
		var other_hop := "Router " + random_ip(used_addresses)
		var addresses := table.keys()
		addresses.erase(destination)
		addresses.shuffle()

		table = {destination: next_hop}
		var half := rows / 2.0
		var extra := randi_range(floori(half), ceili(half)) - 1
		extra = mini(extra, addresses.size())
		for j in range(extra):
			table[addresses[j]] = next_hop
		var branch_pcs: Array[String] = []
		while table.size() < rows:
			var pc := random_ip(used_addresses)
			table[pc] = other_hop
			branch_pcs.append(pc)
		add_branch(other_hop, branch_pcs, tables, used_addresses)

		router = "Router " + random_ip(used_addresses)
		tables[router] = shuffle_rows(table)

	level.title = "Random Routing Level"
	level.intro = "Deliver the packet to its destination."
	level.start_router = router
	level.destinations = [destination]
	level.routing_tables = tables
	level.guided_first_packet = false

	return level


static func add_branch(router: String, pcs: Array[String], tables: Dictionary, used_addresses: Array[String]) -> void:
	var table := {}
	table[pcs[0]] = pcs[0]
	if pcs.size() > 1:
		var rest: Array[String] = pcs.slice(1)
		var hop := rest[0]
		if rest.size() > 1:
			hop = "Router " + random_ip(used_addresses)
			add_branch(hop, rest, tables, used_addresses)
		for pc in rest:
			table[pc] = hop
	tables[router] = table


static func shuffle_rows(table: Dictionary) -> Dictionary:
	var addresses := table.keys()
	addresses.shuffle()
	var shuffled := {}
	for ip in addresses:
		shuffled[ip] = table[ip]
	return shuffled


static func random_ip(used: Array[String]) -> String:
	var address := "10.0.0.%d" % randi_range(2, 254)

	while address in used:
		address = "10.0.0.%d" % randi_range(2, 254)

	used.append(address)

	return address
