extends RefCounted

const SIZE := 8


static func for_ip(ip: String) -> String:
	if not ip.is_valid_ip_address() or ":" in ip:
		return ""
	var last_dot := ip.rfind(".")
	var last_octet := ip.substr(last_dot + 1).to_int()
	var first := last_octet - last_octet % SIZE
	return "%s%d–%d" % [ip.left(last_dot + 1), first, first + SIZE - 1]


static func is_group(entry: String) -> bool:
	return "–" in entry and for_ip(entry.get_slice("–", 0)) == entry


static func matching_entry(table: Dictionary, ip: String) -> String:
	if not ip.is_valid_ip_address():
		return ""
	if table.has(ip):
		return ip
	var group := for_ip(ip)
	return group if table.has(group) else ""
