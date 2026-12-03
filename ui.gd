extends Node2D
## Shared drawing kit for the screens in front of the stage (title.gd) and over it (hud.gd):
## the GUI pack's panel, buttons and bars, outlined text, upgrade icons, and the rift.

const Data := preload("res://data.gd")
const INK := Color("07030f") # the dark inside a rift

var panel := StyleBoxTexture.new()

@onready var game = get_parent()
@onready var combat = $"../Combat"
@onready var button: Texture2D = load("res://gui/button.png") # 4 frames of 96x24: plain, lit, pressed, dim
@onready var bar: Texture2D = load("res://gui/bar.png")
@onready var header: Texture2D = load("res://gui/header.png")
@onready var font: Font = load(Data.FONT)
@onready var icons := {16: load(Data.ICON_SHEET % [16, 16]), 32: load(Data.ICON_SHEET % [32, 32])}


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST # crisp pixel art
	panel.texture = load("res://gui/panel.png")
	panel.set_texture_margin_all(24)


func text(at: Vector2, body: String, align: HorizontalAlignment, width: float, font_size: int, color := Color.WHITE) -> void: # outlined, so it reads over any backdrop
	draw_multiline_string_outline(font, at, body, align, width, font_size, -1, 6, Color(0, 0, 0, 0.85))
	draw_multiline_string(font, at, body, align, width, font_size, -1, color)


func box(r: Rect2, zoom := 3.0) -> void: # a nine-slice panel from the GUI pack
	draw_set_transform(r.position, 0, Vector2(zoom, zoom))
	draw_style_box(panel, Rect2(Vector2.ZERO, r.size / zoom))
	draw_set_transform(Vector2.ZERO)


func draw_button(r: Rect2, label: String, frame: int, label_color := Color.WHITE, tone := Color.WHITE) -> void: # frame: 0 plain, 1 lit, 3 dim
	draw_texture_rect_region(button, r, Rect2(frame * 96, 0, 96, 24), tone)
	text(Vector2(r.position.x, r.position.y + 43), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, label_color)


func meter(at: Vector2, part: float, col: Color) -> void: # the GUI pack's bar frame (285x51), filled part of the way
	draw_rect(Rect2(at + Vector2(18, 21), Vector2(249, 15)), Color(0.08, 0.04, 0.12))
	draw_rect(Rect2(at + Vector2(18, 21), Vector2(249 * part, 15)), col)
	draw_texture_rect(bar, Rect2(at, Vector2(285, 51)), false)


func icon(upgrade: String, at: Vector2, px: int, zoom: int, tone := Color.WHITE) -> void: # an upgrade's icon from the 16px or 32px sheet
	draw_texture_rect_region(icons[px], Rect2(at, Vector2(px, px) * zoom), Data.icon_src(Data.ICONS[upgrade], px), tone)


func rift_static(col: Color, t: float) -> void: # bands of a rift's colour tearing across the screen
	var size := get_viewport_rect().size
	for i in 14:
		var y := fposmod(sin(i * 91.7 + floorf(t * 24) * 13.1) * 43758.5, 1.0) * size.y
		draw_rect(Rect2(0, floorf(y / 4) * 4, size.x, 4 + i % 3 * 4), col)


func iris(eye: Vector2, hole: float, col: Color, t: float) -> void: # darkness everywhere outside a round hole, ringed by a rift's rim
	var reach := get_viewport_rect().size.length()
	draw_arc(eye, hole + reach, 0, TAU, 96, INK, reach * 2)
	rim(eye, hole, col, t)


func rim(eye: Vector2, r: float, col: Color, t: float) -> void: # a rift's edge: broken arcs turning against each other, and shards flung off them
	for i in 3:
		for j in 6:
			var a := t * 5 * (1 if i % 2 == 0 else -1) + j * TAU / 6 + i
			draw_arc(eye, r + 6 + i * 10, a, a + 0.7, 12, Color.WHITE if i == 0 else Color(col, 0.9 - i * 0.25), 6 - i)
	for j in 10:
		var a := j * TAU / 10 - t * 3
		var far := r + 30 + fposmod(t * 220 + j * 37, 90)
		draw_line(eye + Vector2.from_angle(a) * (r + 24), eye + Vector2.from_angle(a) * far, Color(col, 0.7), 4)
