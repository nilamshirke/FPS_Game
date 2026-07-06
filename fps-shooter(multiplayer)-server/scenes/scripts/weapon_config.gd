class_name WeaponConfig

const WEAPON_DATA = {
	0 : {"name" : "Rifle", "damage" : 7, "accuracy" : 0.9, "projectiles" : 1},
	1 : {"name" : "SniperRifle", "damage" : 100, "accuracy" : 1, "projectiles" : 1},
	2 : {"name" : "Shotgun", "damage" : 10, "accuracy" : 0.3, "projectiles" : 10},
	3 : {"name" : "Pistol", "damage" : 10, "accuracy" : 0.8, "projectiles" : 1},
	4 : {"name" : "Knife", "damage" : 15, "accuracy" : 1, "projectiles" : 1}
}

static func get_weapon_data(weapon_id):
	return WEAPON_DATA.get(weapon_id)
