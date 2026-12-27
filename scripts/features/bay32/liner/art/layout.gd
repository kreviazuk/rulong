extends RefCounted

# Local metres in the ship frame. Deck centre is (0,0), bow faces -Z.
const POINTS = {
	"deck": {
		"spawn": Vector2(0,11.2), "board": Vector2(0,8.2),
		"view": Vector2(0,-6.5), "cabin": Vector2(-4.7,-1.5),
		"dining": Vector2(4.7,-1.5), "return": Vector2(0,6.4)
	},
	"cabin": {"exit": Vector2(0,2.8), "bag": Vector2(2.55,-.2), "view": Vector2(0,-2.4)},
	"dining": {"exit": Vector2(0,3.55), "meal": Vector2(-3,-.3), "dance": Vector2(2.55,-1)}
}

# The bounding areas already include room for the player's shoulders.
static func free_point(floor_id:String, p:Vector2) -> bool:
	var x := absf(p.x)
	var z := p.y
	match floor_id:
		"deck":
			if z >= 7.25:
				return x <= 1.08 and z <= 11.95
			if x > 7.47 or z < -7.33:
				return false
			if z < 1.25 and x > 2.49:
				return absf(x-4.7) <= .99 and z >= -2.04
			if z > 2.95 and x > 3.09:
				return false
			if z > 5.98 and x > 1.87:
				return false
			return true
		"cabin":
			if z < -2.95 or z > 3.17 or x > 4.76:
				return false
			if p.x < -1.07 and z < .68: # Bed and bedside tables
				return false
			if p.x > 1.27 and z < -.66: # Luggage shelf
				return false
			if p.x > 3.56 and z < 1.18:
				return false
			return x < 3.28 or z < 1.32
		"dining":
			if x > 5.89 or z < -3.61 or z > 3.82:
				return false
			if p.x < -1.04 and z < -.89: # Dinner service
				return false
			if p.x < -3.92 or (x > 3.5 and z > 1.42):
				return false
			return p.x < 4.7 or z > -.35
	return false

static func height(floor_id:String, p:Vector2) -> float:
	if floor_id == "deck":
		if p.y > 7.7:
			return (7.7-p.y)*.13
		if absf(p.x) > 3.4:
			return clampf(1.-p.y,0.,2.24)*.5
	return 0.
