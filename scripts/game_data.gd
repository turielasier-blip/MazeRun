extends RefCounted
class_name AshfallData

const HERO_NAMES := ["Rook", "Vela", "Mica", "Bront", "Nyx", "Sol", "Kestrel", "Morrow", "Pip", "Vex", "Oriel", "Juniper", "Cinder", "Atlas", "Sable", "Flick", "Tamsin", "Kairo", "Moss", "Riven", "Echo", "Bramble", "Iris", "Knox", "Lumen", "Dax", "Wisp", "Orca", "Zed", "Fern", "Quill", "Rhea", "Bolt", "Marlow", "Astra", "Grit", "Nori", "Vale", "Cipher", "Ember"]
const ROLES := ["Vanguardia", "Médica", "Pistolero", "Ingeniera", "Exploradora", "Demoledora", "Francotiradora", "Guardiana", "Arcanista", "Berserker"]
const WEAPON_NAMES := ["Filo solar", "Pulso restaurador", "Doble revólver", "Dron centinela", "Kunai espectral", "Mortero de bolsillo", "Rifle de escarcha", "Égida prismática", "Orbe del vacío", "Hacha volcánica"]
const COLORS := ["#ffb84d", "#62e5cc", "#ff776f", "#72bfff", "#c98aff", "#ff704e", "#9de8ff", "#8de0ab", "#d2a0ff", "#fa5c7d"]
const WEAPONS := [
	{"name":"Filo solar", "kind":"slash", "damage":26.0, "cooldown":0.72, "range":106.0, "color":"#ffe26c"},
	{"name":"Pulso restaurador", "kind":"bolt", "damage":16.0, "cooldown":0.42, "range":470.0, "color":"#67f0d7"},
	{"name":"Doble revólver", "kind":"fan", "damage":12.0, "cooldown":0.55, "range":530.0, "color":"#ffb575"},
	{"name":"Dron centinela", "kind":"drone", "damage":14.0, "cooldown":0.78, "range":380.0, "color":"#73c6ff"},
	{"name":"Kunai espectral", "kind":"pierce", "damage":22.0, "cooldown":0.62, "range":620.0, "color":"#d79cff"},
	{"name":"Mortero de bolsillo", "kind":"bomb", "damage":38.0, "cooldown":1.1, "range":390.0, "color":"#ff875a"},
	{"name":"Rifle de escarcha", "kind":"pierce", "damage":30.0, "cooldown":0.84, "range":720.0, "color":"#a9eeff"},
	{"name":"Égida prismática", "kind":"slash", "damage":20.0, "cooldown":0.9, "range":126.0, "color":"#91ffdc"},
	{"name":"Orbe del vacío", "kind":"orbit", "damage":18.0, "cooldown":0.58, "range":145.0, "color":"#cd8aff"},
	{"name":"Hacha volcánica", "kind":"bomb", "damage":42.0, "cooldown":1.25, "range":330.0, "color":"#ff5e57"}]
const BIOMES := [
	{"name":"Asfalto urbano", "sub":"Cruces rotos bajo la lluvia", "floor":"#303b4a", "detail":"#546170", "accent":"#74e6d2", "motif":0},
	{"name":"Bosque mutante", "sub":"Raíces vivas y esporas", "floor":"#263b35", "detail":"#3b5a45", "accent":"#a6ef76", "motif":1},
	{"name":"Desierto de caos", "sub":"Cañones de vidrio rojo", "floor":"#664536", "detail":"#916747", "accent":"#ffc768", "motif":2},
	{"name":"Laboratorio IX", "sub":"La alarma nunca se apagó", "floor":"#34444b", "detail":"#506970", "accent":"#65e7f2", "motif":3},
	{"name":"Ruinas antiguas", "sub":"Piedra hueca, eco profundo", "floor":"#484053", "detail":"#65596c", "accent":"#e5bd7c", "motif":4},
	{"name":"Nieve perpetua", "sub":"El viento esconde sus pasos", "floor":"#546779", "detail":"#7c98a9", "accent":"#b8f4ff", "motif":5},
	{"name":"Volcán despierto", "sub":"El suelo respira magma", "floor":"#472d32", "detail":"#744044", "accent":"#ff7850", "motif":6},
	{"name":"Ciberciudad", "sub":"Neón sobre calles vacías", "floor":"#272641", "detail":"#454365", "accent":"#ee73ed", "motif":7},
	{"name":"Pantano luminiscente", "sub":"Luces que miran de vuelta", "floor":"#293d43", "detail":"#3b5d57", "accent":"#72f0bc", "motif":8},
	{"name":"Dimensión del vacío", "sub":"La realidad se deshilacha", "floor":"#272b40", "detail":"#414866", "accent":"#9e9cff", "motif":9}]
const ENEMIES := [
	{"name":"Rastreador", "hp":34.0, "speed":85.0, "damage":9.0, "radius":17.0, "color":"#eb6671", "kind":"chase"},
	{"name":"Corredor", "hp":24.0, "speed":145.0, "damage":8.0, "radius":13.0, "color":"#ffc15e", "kind":"fast"},
	{"name":"Tirador", "hp":42.0, "speed":42.0, "damage":8.0, "radius":16.0, "color":"#aa8cff", "kind":"ranged"},
	{"name":"Bruto", "hp":112.0, "speed":34.0, "damage":20.0, "radius":25.0, "color":"#ff865d", "kind":"tank"},
	{"name":"Acechador", "hp":48.0, "speed":96.0, "damage":12.0, "radius":15.0, "color":"#6fd3ec", "kind":"flank"},
	{"name":"Explosivo", "hp":30.0, "speed":82.0, "damage":24.0, "radius":16.0, "color":"#ffe66e", "kind":"boom"},
	{"name":"Invocador", "hp":70.0, "speed":38.0, "damage":10.0, "radius":20.0, "color":"#a6df7b", "kind":"summon"},
	{"name":"Guardia", "hp":84.0, "speed":53.0, "damage":15.0, "radius":20.0, "color":"#97a9c5", "kind":"chase"}]
const UPGRADES := [
	{"name":"Filo calibrado", "desc":"Daño de armas +20%", "stat":"damage", "amount":0.2, "icon":"✦", "color":"#ff816f"},
	{"name":"Núcleo rápido", "desc":"Cadencia +16%", "stat":"rate", "amount":0.16, "icon":"➤", "color":"#ffca69"},
	{"name":"Botas de impulso", "desc":"Velocidad +22%", "stat":"speed", "amount":0.22, "icon":"↯", "color":"#76e3cf"},
	{"name":"Placas de bastión", "desc":"Armadura +2", "stat":"armor", "amount":2.0, "icon":"⬟", "color":"#85c9ff"},
	{"name":"Corazón extra", "desc":"Vida máxima y actual +25", "stat":"hp", "amount":25.0, "icon":"♥", "color":"#ff7187"},
	{"name":"Munición perforante", "desc":"Proyectiles atraviesan +1", "stat":"pierce", "amount":1.0, "icon":"➶", "color":"#a99cff"},
	{"name":"Imán astral", "desc":"Radio de recogida +55%", "stat":"magnet", "amount":0.55, "icon":"◉", "color":"#68e9e2"},
	{"name":"Guantes de precisión", "desc":"Crítico +8%", "stat":"crit", "amount":0.08, "icon":"✧", "color":"#ffd87b"},
	{"name":"Regenerador", "desc":"Regenera 1.2 de vida/s", "stat":"regen", "amount":1.2, "icon":"+", "color":"#82e8a7"},
	{"name":"Cargador ampliado", "desc":"Proyectiles extra +1", "stat":"shots", "amount":1.0, "icon":"◈", "color":"#b7a0ff"}]
const DROPS := {"magnet":0.012, "bomb":0.015, "xp_boost":0.025, "coin_boost":0.03, "heal":0.028}
const UPGRADE_WEAPONS := [2,3,4,5,6,7,8,9]

static func hero(i: int) -> Dictionary:
	var n := posmod(i, HERO_NAMES.size())
	var role := n % 10
	var tier := int(n / 10)
	var weapon: Dictionary = WEAPONS[role].duplicate(true)
	weapon.name = "%s's %s" % [HERO_NAMES[n], str(weapon.name)]
	return {"id":n, "name":HERO_NAMES[n], "role":ROLES[role], "weapon":weapon, "color":Color(COLORS[role]), "hp":float(95 + role * 3 + tier * 4), "speed":float(224 + ((role * 13 + tier * 7) % 46)), "armor":float((role + tier) % 4), "damage":1.0 + float(((role * 7 + tier * 3) % 13) - 6) * 0.035, "crit":0.04 + float((role * 3 + tier) % 7) * 0.01, "cost":0 if n == 0 else 35 + n * 18, "tagline":"%s · firma: %s" % [ROLES[role], weapon.name]}

static func enemy(i: int, wave: int, level: int, boss: bool = false) -> Dictionary:
	if boss:
		var scale := 1.0 + float(wave - 1) * 0.20 + float(level - 1) * 0.12
		return {"name":"HERALDO DE LA GRIETA", "hp":900.0 * scale, "speed":48.0 + minf(38.0, wave * 1.3), "damage":24.0 * scale, "radius":44.0, "color":"#ff668e", "kind":"boss", "boss":true}
	var e: Dictionary = ENEMIES[posmod(i, ENEMIES.size())].duplicate(true)
	var scale := 1.0 + float(wave - 1) * 0.13 + float(level - 1) * 0.08
	e.hp = float(e.hp) * scale
	e.speed = float(e.speed) * (1.0 + minf(0.65, float(wave - 1) * 0.012))
	e.damage = float(e.damage) * scale
	e.boss = false
	return e

