class_name BossAttacks
extends RefCounted
## Lista ataków bossa. Tu najłatwiej balansować walkę i dodawać nowe ciosy.
##
## Czasy są w sekundach od początku ataku (w fazie 2 boss gra je ~12% szybciej):
##   windup  – zamach / zapowiedź (tu gracz ma zareagować)
##   active  – moment ciosu
##   recover – odpoczynek bossa po ciosie (okno na kontratak)
##   track   – ułamek zamachu, przez który boss obraca się za graczem
##
## hits: lista stref obrażeń sprawdzanych między t0 a t1:
##   "circle"  – koło w miejscu offset (lokalnie, -Z = przód bossa)
##   "self"    – koło wokół bossa
##   "cone"    – stożek przed bossem (radius, half_angle w stopniach)
##   "contact" – zderzenie z bossem (szarża)
##   "land"    – koło w miejscu lądowania skoku
##
## next: szansa na kontynuację combo [faza 1, faza 2]
## anim: nazwa animacji w boss_model.gd

const LIST := {
	"slam": {
		"anim": "slam", "phase": 1, "min_range": 0.0, "max_range": 5.2, "weight": 3.0, "cooldown": 0.0,
		"windup": 1.0, "active": 0.16, "recover": 1.3, "track": 0.75, "step": 1.6,
		"hits": [
			{"t0": 1.0, "t1": 1.16, "shape": "circle", "offset": Vector3(0.9, 0, -3.5), "radius": 2.2, "damage": 38.0, "heavy": true},
		],
		"impact_at": 1.0, "impact_offset": Vector3(0.9, 0, -3.5), "impact_strength": 1.0,
		"next": {"stomp": [0.15, 0.3]},
	},
	"sweep": {
		"anim": "sweep", "phase": 1, "min_range": 0.0, "max_range": 5.6, "weight": 3.0, "cooldown": 0.0,
		"windup": 0.8, "active": 0.3, "recover": 0.85, "track": 0.85, "step": 1.2,
		"hits": [
			{"t0": 0.84, "t1": 1.06, "shape": "cone", "radius": 5.6, "half_angle": 95.0, "damage": 28.0, "heavy": false},
		],
		"next": {"sweep_back": [0.45, 0.7]},
	},
	"sweep_back": {
		"anim": "sweep_back", "phase": 1, "followup_only": true,
		"windup": 0.45, "active": 0.3, "recover": 1.0, "track": 0.9, "step": 1.2,
		"hits": [
			{"t0": 0.49, "t1": 0.71, "shape": "cone", "radius": 5.6, "half_angle": 95.0, "damage": 28.0, "heavy": false},
		],
		"next": {"slam": [0.0, 0.5]},
	},
	"stomp": {
		"anim": "stomp", "phase": 1, "min_range": 0.0, "max_range": 3.8, "weight": 1.5, "cooldown": 2.5,
		"windup": 0.6, "active": 0.1, "recover": 0.9, "track": 0.0,
		"hits": [
			{"t0": 0.6, "t1": 0.7, "shape": "self", "radius": 3.6, "damage": 20.0, "heavy": true},
		],
		"impact_at": 0.6, "impact_offset": Vector3(0.6, 0, -0.6), "impact_strength": 0.6,
	},
	"charge": {
		"anim": "charge", "phase": 1, "min_range": 6.5, "max_range": 40.0, "weight": 2.5, "cooldown": 4.0,
		"windup": 0.85, "active": 1.15, "recover": 1.0, "track": 1.0,
		"dash": 12.0, "homing": 35.0,
		"hits": [
			{"t0": 0.85, "t1": 2.0, "shape": "contact", "radius": 2.3, "damage": 30.0, "heavy": true},
		],
	},
	"jump": {
		"anim": "jump", "phase": 1, "min_range": 5.5, "max_range": 40.0, "weight": 2.2, "cooldown": 8.0,
		"windup": 0.7, "active": 1.05, "recover": 1.45, "track": 1.0, "jump": true,
		"hits": [
			{"t0": 1.75, "t1": 1.85, "shape": "land", "radius": 4.2, "damage": 45.0, "heavy": true},
		],
		"impact_at": 1.75, "impact_strength": 1.4,
		"shockwave": {"at": 1.75, "min_phase": 2, "speed": 9.0, "max_radius": 16.0, "band": 1.0, "damage": 22.0},
	},
	# --- Faza 2 (poniżej 50% HP) ---
	"delayed_slam": {
		"anim": "delayed_slam", "phase": 2, "min_range": 0.0, "max_range": 5.0, "weight": 2.0, "cooldown": 3.0,
		"windup": 1.75, "active": 0.16, "recover": 1.2, "track": 0.85, "step": 1.6,
		"hits": [
			{"t0": 1.75, "t1": 1.91, "shape": "circle", "offset": Vector3(0.9, 0, -3.5), "radius": 2.2, "damage": 40.0, "heavy": true},
		],
		"impact_at": 1.75, "impact_offset": Vector3(0.9, 0, -3.5), "impact_strength": 1.1,
	},
	"shockwave_slam": {
		"anim": "slam", "phase": 2, "min_range": 0.0, "max_range": 14.0, "weight": 2.2, "cooldown": 6.0,
		"windup": 1.15, "active": 0.16, "recover": 1.4, "track": 0.8,
		"hits": [
			{"t0": 1.15, "t1": 1.31, "shape": "circle", "offset": Vector3(0.9, 0, -3.5), "radius": 2.2, "damage": 36.0, "heavy": true},
		],
		"impact_at": 1.15, "impact_offset": Vector3(0.9, 0, -3.5), "impact_strength": 1.3,
		"shockwave": {"at": 1.15, "min_phase": 2, "speed": 9.5, "max_radius": 17.0, "band": 1.0, "damage": 24.0},
	},
}
