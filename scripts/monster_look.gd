@tool
class_name MonsterLook
extends RefCounted
## Decides what a monster looks like and what it is called. The same seed always
## gives the same monster, so a save file only needs the number.
##
## Change this carefully once saves exist: a new roll in the middle of from_seed()
## changes every monster. Add new rolls at the end.

# The first five lists start like the ones in the browser game.
const HUES: Array[float] = [.01, .07, .12, .16, .27, .4, .5, .56, .62, .74, .83, .92]
const EYES: Array[String] = ["round", "oval", "wide", "sleepy", "sparkle", "dot", "cat"]
const BROWS: Array[String] = ["thin", "thick", "arc", "none", "none"]
const NOSES: Array[String] = ["dot", "button", "triangle", "none", "snout"]
const MOUTHS: Array[String] = ["smile", "cat", "small", "tooth", "fangs", "underbite"]
const TOPS: Array[String] = ["sprout", "curl", "tuft", "bump", "none", "horns", "mohawk", "mushrooms", "feelers", "flower", "crystals"]
const BACKS: Array[String] = ["none", "spikes", "bumps"]
const PATTERNS: Array[String] = ["none", "none", "spots", "eye_bags"]
const CHEEKS: Array[String] = ["blush", "blush", "freckles", "none"]
const SYLLABLES: Array[String] = ["Mi", "Po", "Nu", "Ki", "Bo", "Lo", "Fi", "Za", "Tu", "Pi", "Ko", "Mo", "Wi", "Ru", "Sa", "Ne", "Pa", "Ju"]

var number := 0
var hue := 0.0
var saturation := 0.7
var lightness := 0.65
var accent_hue := 0.0
var iris_hue := 0.0
var head := Vector3.ONE
var body := Vector2.ONE
var eyes := "round"
var eye_size := 1.0
var eye_gap := 0.25
var eye_height := 0.1
var one_eye := false
var odd_eyes := false
var brows := "none"
var nose := "button"
var mouth := "smile"
var mouth_width := 0.14
var muzzle := true
var top := "horns"
var back := "spikes"
var pattern := "none"
var belly := true
var cheeks := "blush"
var claws := true
## These come from raising the monster, not from the seed.
var align := 0.0
var beast_level := 0
## Worn animal parts: slot -> animal.
var equip: Dictionary = {}


static func from_seed(seed_number: int) -> MonsterLook:
	var dice := Dice.new(seed_number)
	var look := MonsterLook.new()
	look.number = seed_number
	look.hue = fposmod(dice.pick(HUES) + dice.between(-0.025, 0.025), 1.0)
	look.saturation = dice.between(0.48, 0.74)
	look.lightness = dice.between(0.58, 0.67)
	look.accent_hue = fposmod(look.hue + dice.pick([0.5, 0.36, -0.36, 0.14, -0.14]), 1.0)
	look.iris_hue = dice.roll()
	look.head = Vector3(dice.between(0.9, 1.14), dice.between(0.9, 1.14), dice.between(0.95, 1.05))
	look.body = Vector2(dice.between(0.84, 1.16), dice.between(0.88, 1.16))
	look.eyes = dice.pick(EYES)
	look.eye_size = dice.between(0.88, 1.18)
	look.eye_gap = dice.between(0.21, 0.29)
	look.eye_height = dice.between(0.06, 0.14)
	look.one_eye = dice.roll() < 0.06
	look.odd_eyes = dice.roll() < 0.12
	look.brows = dice.pick(BROWS)
	look.nose = dice.pick(NOSES)
	look.mouth = dice.pick(MOUTHS)
	look.mouth_width = dice.between(0.1, 0.18)
	look.muzzle = dice.roll() < 0.6
	look.top = dice.pick(TOPS)
	look.back = dice.pick(BACKS)
	look.pattern = dice.pick(PATTERNS)
	look.belly = dice.roll() < 0.75
	look.cheeks = dice.pick(CHEEKS)
	look.claws = dice.roll() < 0.6
	return look


## Skin colour as hue, saturation, lightness. Light monsters get paler, dark ones
## darker and more purple, devilish ones red. Same formula as in the browser game.
func skin_hsl() -> Vector3:
	var strength := _skin_change(absf(align))
	var good := strength if align > 0.0 else 0.0
	var bad := strength if align < 0.0 else 0.0
	var devil := smoothstep(80.0, 100.0, -align) * 0.3
	var h := _turn_hue(_turn_hue(hue, 0.76, bad * 0.32), 0.99, devil)
	return Vector3(h, clampf(saturation - good * 0.2 - bad * 0.25 + devil * 0.25, 0.1, 1.0),
		clampf(lightness + good * 0.15 - bad * 0.44 + devil * 0.04, 0.2, 0.8))


func _skin_change(amount: float) -> float:
	if amount < 15.0:
		return 0.0
	if amount < 25.0:
		return remap(amount, 15.0, 25.0, 0.0, 0.12)
	if amount < 40.0:
		return remap(amount, 25.0, 40.0, 0.12, 0.4)
	if amount < 60.0:
		return 0.4
	return remap(minf(amount, 80.0), 60.0, 80.0, 0.4, 0.5) + maxf(0.0, amount - 80.0) / 20.0 * 0.1


func _turn_hue(from: float, to: float, amount: float) -> float:
	return fposmod(from + wrapf(to - from, -0.5, 0.5) * amount, 1.0)


## Same name rule as in the browser game.
static func name_from_seed(seed_number: int) -> String:
	var dice := Dice.new(seed_number * 7 + 3)
	var count := 3 if dice.roll() < 0.35 else 2
	var result := ""
	for i in count:
		result += dice.pick(SYLLABLES)
	return result


static func random_seed() -> int:
	return randi_range(0, 999_999_999)


static func from_hsl(h: float, s: float, l: float) -> Color:
	var v := l + s * minf(l, 1.0 - l)
	return Color.from_hsv(fposmod(h, 1.0), 0.0 if v <= 0.0 else 2.0 * (1.0 - l / v), v)


## Random numbers from a seed. Works exactly like rng() in the browser game.
class Dice:
	var _state: int

	func _init(seed_number: int) -> void:
		_state = seed_number & 0xFFFFFFFF

	func roll() -> float:
		_state = (_state + 0x6D2B79F5) & 0xFFFFFFFF
		var t := _times(_state ^ (_state >> 15), 1 | _state)
		t = ((t + _times(t ^ (t >> 7), 61 | t)) & 0xFFFFFFFF) ^ t
		return float(t ^ (t >> 14)) / 4294967296.0

	func between(low: float, high: float) -> float:
		return low + (high - low) * roll()

	func pick(list: Array) -> Variant:
		return list[int(roll() * list.size())]

	func _times(a: int, b: int) -> int:
		return (a * b) & 0xFFFFFFFF
