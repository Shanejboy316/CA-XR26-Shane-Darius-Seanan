extends RefCounted

const LEVEL = preload("res://routing/routing_level.gd")
const AddressGroup = preload("res://routing/address_group.gd")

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
	var groups := range(0, 256, AddressGroup.SIZE)
	groups.shuffle()
	var destination := random_pc(groups)
	var other_destination := random_pc(groups)
	var tables: Dictionary = {}

	# Start at the two PCs and work back towards the first router.
	var router := "Router " + random_ip(used_addresses)
	var table := {destination: destination, other_destination: other_destination}
	tables[router] = make_table(table)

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
			var pc := random_pc(groups)
			table[pc] = other_hop
			branch_pcs.append(pc)
		add_branch(other_hop, branch_pcs, tables, used_addresses)

		router = "Router " + random_ip(used_addresses)
		tables[router] = make_table(table)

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
	tables[router] = make_table(table)


static func make_table(hosts: Dictionary) -> Dictionary:
	var addresses := hosts.keys()
	addresses.shuffle()
	var table := {}
	for ip: String in addresses:
		var hop: String = hosts[ip]
		var entry := ip if hop == ip else AddressGroup.for_ip(ip)
		table[entry] = hop
	return table


static func random_pc(groups: Array) -> String:
	var first: int = groups.pop_back()
	return "10.0.0.%d" % (first + randi_range(1, AddressGroup.SIZE - 2))


static func random_ip(used: Array[String]) -> String:
	var address := "10.0.1.%d" % randi_range(2, 254)

	while address in used:
		address = "10.0.1.%d" % randi_range(2, 254)

	used.append(address)

	return address
