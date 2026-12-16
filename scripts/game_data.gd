extends RefCounted
class_name GameData

const CHARACTER_NAMES := [
	"Vanguard", "Ember", "Frost", "Volt", "Warden", "Ranger", "Oracle", "Ravager", "Medic", "Gambler",
	"Sentinel", "Pyromancer", "Cryomancer", "Stormcaller", "Bulwark", "Deadeye", "Scholar", "Berserker", "Alchemist", "Trickster",
	"Nomad", "Sunblade", "Duskveil", "Machinist", "Reaper", "Wayfarer", "Runesmith", "Wildheart", "Field Doc", "Fortune",
	"Ironclad", "Ashborn", "Glacier", "Arcstrider", "Stoneguard", "Longshot", "Sage", "Bloodfang", "Chemist", "Mirage"
]
const ARCHETYPES := [
	{"tag":"Balanced", "color":Color("#56d8c0"), "stats":{"max_hp":0, "damage":0, "attack_speed":0, "move_speed":0, "armor":0, "crit":0, "range":0}},
	{"tag":"Blaster", "color":Color("#ff815e"), "stats":{"damage":0.24, "max_hp":-8, "attack_speed":-0.08}},
	{"tag":"Glacier", "color":Color("#75caff"), "stats":{"max_hp":14, "move_speed":-0.12, "armor":1}},
	{"tag":"Spark", "color":Color("#f2dc68"), "stats":{"attack_speed":0.22, "damage":-0.12}},
	{"tag":"Bulwark", "color":Color("#b7a0ff"), "stats":{"max_hp":24, "armor":2, "move_speed":-0.16}},
	{"tag":"Hunter", "color":Color("#8dd777"), "stats":{"range":0.28, "crit":0.08, "max_hp":-6}},
	{"tag":"Sage", "color":Color("#d9a8ff"), "stats":{"xp_gain":0.25, "damage":-0.1}},
	{"tag":"Berserk", "color":Color("#ff5d70"), "stats":{"damage":0.32, "max_hp":-16, "move_speed":0.1}},
	{"tag":"Medic", "color":Color("#67e2a2"), "stats":{"max_hp":12, "regen":0.8, "damage":-0.12}},
	{"tag":"Fortune", "color":Color("#f6b756"), "stats":{"luck":0.24, "crit":0.05, "max_hp":-4}}
]
const WEAPONS := ["Pulse Pistol", "Ember Wand", "Frost Needle", "Arc Repeater", "Guard Axe", "Longshot", "Rune Orb", "Ripper", "Field Kit", "Lucky Coin"]
const MAPS := [
	{"name":"Verdant Expanse", "subtitle":"Moss, ancient stone and open sightlines", "color":Color("#24483e"), "accent":Color("#77d99c"), "obstacle":"ruins"},
	{"name":"Ashen Foundry", "subtitle":"A furnace world of iron and ember", "color":Color("#49302d"), "accent":Color("#ff895c"), "obstacle":"pillars"},
	{"name":"Glacier Rift", "subtitle":"Blue ice under a shattered sky", "color":Color("#263c57"), "accent":Color("#83d8ff"), "obstacle":"crystals"},
	{"name":"Neon Undercity", "subtitle":"Rain-soaked streets beneath the grid", "color":Color("#30294c"), "accent":Color("#d279ff"), "obstacle":"blocks"},
	{"name":"Sunken Temple", "subtitle":"Forgotten halls claimed by the tide", "color":Color("#3d4536"), "accent":Color("#ebce78"), "obstacle":"columns"},
	{"name":"Void Garden", "subtitle":"A living island adrift in darkness", "color":Color("#342b47"), "accent":Color("#ed79bf"), "obstacle":"spires"}
]
const UPGRADE_POOL := [
	{"name":"Sharpened Edge", "stat":"damage", "amount":0.15, "desc":"Deal 15% more damage"},
	{"name":"Quick Hands", "stat":"attack_speed", "amount":0.14, "desc":"Attack 14% faster"},
	{"name":"Fleet Foot", "stat":"move_speed", "amount":0.12, "desc":"Move 12% faster"},
	{"name":"Vital Core", "stat":"max_hp", "amount":16.0, "desc":"Gain 16 maximum health"},
	{"name":"Iron Skin", "stat":"armor", "amount":1.0, "desc":"Reduce incoming damage by 1"},
	{"name":"Keen Eye", "stat":"crit", "amount":0.08, "desc":"Gain 8% critical chance"},
	{"name":"Long Reach", "stat":"range", "amount":0.14, "desc":"Increase weapon range by 14%"},
	{"name":"Magnetism", "stat":"magnet", "amount":2.0, "desc":"Collect XP from farther away"},
	{"name":"Scavenger", "stat":"xp_gain", "amount":0.12, "desc":"Gain 12% more experience"},
	{"name":"Regeneration", "stat":"regen", "amount":0.5, "desc":"Recover 0.5 health per second"}
]
const DROP_CHANCES := {"magnet":0.018, "bomb":0.025, "xp_boost":0.035, "coin_boost":0.04, "heal":0.035}

static func character(index: int) -> Dictionary:
	var archetype: Dictionary = ARCHETYPES[index % ARCHETYPES.size()]
	var stats: Dictionary = archetype.stats.duplicate(true)
	var variant := int(index / ARCHETYPES.size())
	stats["damage"] = float(stats.get("damage", 0.0)) + (variant - 1.5) * 0.035
	stats["max_hp"] = float(stats.get("max_hp", 0.0)) + (1.5 - variant) * 2.5
	stats["crit"] = float(stats.get("crit", 0.0)) + variant * 0.012
	return {"id":index, "name":CHARACTER_NAMES[index], "tag":archetype.tag, "color":archetype.color, "stats":stats, "weapon":WEAPONS[index % WEAPONS.size()], "unlock_cost":0 if index == 0 else 35 + index * 18}

static func hp_scale(round_number: int, map_index: int) -> float:
	return 1.0 + (round_number - 1) * 0.17 + map_index * 0.12

static func damage_scale(round_number: int, map_index: int) -> float:
	return 1.0 + (round_number - 1) * 0.085 + map_index * 0.045

static func boss_scale(round_number: int, map_index: int) -> float:
	return (4.0 + round_number * 0.48) * (1.0 + map_index * 0.1)

