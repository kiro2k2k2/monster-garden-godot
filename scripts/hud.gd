class_name Hud
extends CanvasLayer
## Everything drawn over the garden: monster card, fruit button, messages, help.

signal feed_pressed
signal refill_pressed
signal new_monster_pressed

var _toast_tween: Tween

@onready var _name_label: Label = %NameLabel
@onready var _love_bar: ProgressBar = %LoveBar
@onready var _love_label: Label = %LoveLabel
@onready var _dash_label: Label = %DashLabel
@onready var _feed_button: Button = %FeedButton
@onready var _count_label: Label = %CountLabel
@onready var _new_button: Button = %NewButton
@onready var _feed_label: Label = %FeedLabel
@onready var _toast: PanelContainer = %Toast
@onready var _toast_label: Label = %ToastLabel
@onready var _help: Control = %Help
@onready var _help_label: Label = %HelpLabel

var _apples := 0


func _ready() -> void:
	_help_label.text = Rules.text("help")
	_toast.modulate.a = 0.0
	_new_button.text = Rules.text("new_monster")
	_new_button.pressed.connect(new_monster_pressed.emit)
	_feed_button.pressed.connect(func() -> void:
		if _apples > 0:
			feed_pressed.emit()
		else:
			refill_pressed.emit())


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo() and event.physical_keycode == KEY_H:
		_help.visible = not _help.visible


func show_monster(monster: Monster) -> void:
	_name_label.text = monster.monster_name
	_love_bar.value = monster.love
	_love_label.text = "%s %d" % [Rules.text("love"), roundi(monster.love)]
	_dash_label.text = Rules.text("dash_cooldown", {"seconds": "%.1f" % Rules.dash_cooldown(monster.love)})


func show_apples(count: int, busy: bool) -> void:
	_apples = count
	_count_label.text = "x%d" % count
	_feed_label.text = Rules.text("feed") if count > 0 else Rules.text("get_apples")
	_feed_button.disabled = busy
	_new_button.disabled = busy


## Middle of the fruit button on screen. The apple starts flying from there.
func feed_button_center() -> Vector2:
	return _feed_button.get_global_rect().get_center()


func toast(message: String) -> void:
	_toast_label.text = message
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(_toast, "modulate:a", 1.0, 0.15)
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)
