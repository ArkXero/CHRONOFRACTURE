extends "res://ui.gd"
## Everything drawn over the stage: health bar, ability panes, Loki's health and words, upgrade picks, pause menu, game over and ending screens.

const SLOT := 64.0 # ability pane size on screen (32px art at 2x)
const CELL := 52.0 # one upgrade's pane in a loadout grid, gap included
const LOADOUT_ROW := 5 # panes per row in the pause menu's loadout
const NAME := ["#.....###..#...#.#####", "#....#...#.#..#....#..", "#....#...#.###.....#..", "#....#...#.#..#....#..", "#####.###..#...#.#####"] # LOKI, as pixels

var lag := 1.0 # Loki's health as shown a moment ago: the pale sliver that drains after a hit

@onready var slot: Texture2D = load("res://gui/slot.png") # 5 frames of 32x32: plain, orange, yellow, red, dim


func _process(d: float) -> void:
	queue_redraw()
	modulate.a = game.gui
	var loki = combat.chief()
	lag = 1.0 if loki == null else maxf(loki.hp / loki.max, lag - 0.25 * d)


func menu_rect(i: int) -> Rect2: # where pause menu entry i sits; game.gd uses this for mouse picking
	var size := get_viewport_rect().size
	var top := (size.y - (Data.MENU.size() * 80 + 160)) / 2 + 96
	return Rect2(size.x / 2 - 144, top + i * 80, 288, 72)


func pick_rect(i: int) -> Rect2: # where upgrade choice i sits; game.gd uses this for mouse picking
	var size := get_viewport_rect().size
	return Rect2(size.x / 2 - 344, size.y * 0.39 + 38 + i * 100, 688, 92)


func main_rect() -> Rect2: # Main Menu on an ending or game over screen
	var size := get_viewport_rect().size
	return Rect2(size.x / 2 - 144, size.y - 120, 288, 72)


func _draw() -> void:
	var size := get_viewport_rect().size
	var center := HORIZONTAL_ALIGNMENT_CENTER
	if game.gui <= 0: # the main menu and the opening: no run to report on yet
		return
	if game.phase in Data.SCREENS:
		text(Vector2(0, size.y * 0.12), Data.SCREENS[game.phase] + "\n\nESC: pause menu", center, size.x, 20)
		draw_summary(Vector2(size.x / 2, size.y * 0.62), Color.WHITE)
		var r := main_rect()
		draw_button(r, "Main Menu", 1 if r.has_point(get_global_mouse_position()) else 0)
	elif game.phase == "fallen":
		draw_fallen(size)
	else:
		draw_health(size)
		draw_abilities(size)
		var loki = combat.chief()
		if loki != null:
			draw_loki_bar(size, clampf(loki.hp / loki.max, 0, 1))
		if game.phase == "pick":
			draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.75))
			var offer := "WAVE %d CLEARED: choose one %s upgrade" % [game.waves, game.uni().name]
			text(Vector2(0, size.y * 0.39), offer, center, size.x, 22) # low enough to clear a toast still on screen
			for i in 3: # one row per choice: icon in a pane, then name and what it does
				var up: Array = game.choices[i]
				var lvl: int = game.loadout.get(up[0], 0)
				var row := pick_rect(i)
				var at := row.position + Vector2(14, 6)
				var hover := row.has_point(get_global_mouse_position())
				if hover:
					draw_rect(row, Color(1, 1, 1, 0.1))
				draw_texture_rect_region(slot, Rect2(at, Vector2(80, 80)), Rect2(64 if hover else 32, 0, 32, 32))
				icon(up[0], at + Vector2(8, 8), 32, 2)
				text(at + Vector2(100, 32), "[%d]  %s  (%s)" % [i + 1, up[0], "Lv %d > %d" % [lvl, lvl + 1] if lvl else "new"], HORIZONTAL_ALIGNMENT_LEFT, 560, 22, Color.GOLD)
				text(at + Vector2(100, 58), up[1], HORIZONTAL_ALIGNMENT_LEFT, 560, 16)
			text(Vector2(0, pick_rect(2).end.y + 26), "click an upgrade, or press 1 / 2 / 3", center, size.x, 13, Color(1, 1, 1, 0.7))
		if game.toast_t > 0:
			text(Vector2(0, size.y * 0.31), game.toast, center, size.x, 20, Color.GOLD)
		if game.phase == "shift":
			draw_shift(size)
		elif game.phase == "taunt":
			draw_taunt(size)
		elif game.phase == "finale": # the screen whites out as Loki bursts, then clears on what is left
			var since: float = game.scene - Data.FINALE.burst
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf(1 + since / 0.5 if since < 0 else 1 - since / 1.4, 0, 1)))
	if game.paused:
		draw_menu(size)


func draw_health(size: Vector2) -> void: # top middle, with the round counter under it
	var at := Vector2(roundf(size.x / 2 - 142), 6)
	meter(at, clampf(combat.hp / combat.stats.maxhp, 0, 1), Color.CRIMSON)
	text(at + Vector2(0, 68), "FINAL ROUND" if game.boss else "ROUND %d / 10" % mini(game.waves + 1, 10), HORIZONTAL_ALIGNMENT_CENTER, 285, 14)


func draw_abilities(size: Vector2) -> void: # top left: one pane per ability, with a bar through it while it cools down
	var stats: Dictionary = combat.stats
	for i in Data.ABILITIES.size():
		var a: Array = Data.ABILITIES[i]
		var at := Vector2(16 + i * (SLOT + 4), 12)
		var owned: bool = stats[a[0]] > 0
		var left: float = maxf(combat.cd.get(a[0], 0.0), 0) / combat.cdmax.get(a[0], 1.0) if owned else 0.0 # share of the cooldown still to run
		var live: bool = (a[0] == "chrono" and combat.slowmo()) or (a[0] == "gauntlet" and combat.charge > 0)
		draw_texture_rect_region(slot, Rect2(at, Vector2(SLOT, SLOT)), Rect2((2 if live else 0 if owned else 4) * 32, 0, 32, 32))
		if owned:
			icon(a[1], at + Vector2(8, 8), 16, 3, Color(1, 1, 1, 0.35 if left > 0 else 1.0))
		if left > 0: # cooldown bar, shrinking to nothing
			draw_rect(Rect2(at + Vector2(4, 26), Vector2(SLOT - 8, 12)), Color(0, 0, 0, 0.75))
			draw_rect(Rect2(at + Vector2(6, 28), Vector2((SLOT - 12) * minf(left, 1), 8)), a[2])
		elif a[0] == "gauntlet" and combat.charge > 0: # the Spell Book has no cooldown: its bar shows the charge instead
			draw_rect(Rect2(at + Vector2(4, 26), Vector2(SLOT - 8, 12)), Color(0, 0, 0, 0.75))
			draw_rect(Rect2(at + Vector2(6, 28), Vector2((SLOT - 12) * combat.charge / 1.5, 8)), combat.tint(true))
		text(at + Vector2(-8, SLOT + 16), combat.key_name(a[0]), HORIZONTAL_ALIGNMENT_CENTER, SLOT + 16, 13, Color.WHITE if owned else Color(1, 1, 1, 0.4))


func draw_loki_bar(size: Vector2, part: float) -> void: # hand-drawn on a 4px grid: gold frame, horns, emerald health in ten cells
	var p := 4.0
	var w := floorf(size.x * 0.5 / p) * p
	var at := Vector2(roundf((size.x - w) / 2), 138) # top middle, below your own health and the round counter
	draw_rect(Rect2(at - Vector2(3, 3) * p, Vector2(w, 0) + Vector2(6, 10) * p), Color("120a1c"))
	draw_rect(Rect2(at - Vector2(2, 2) * p, Vector2(w, 0) + Vector2(4, 8) * p), Data.GOLD)
	draw_rect(Rect2(at - Vector2(2, -5) * p, Vector2(w, 0) + Vector2(4, 1) * p), Color("9c6b12")) # shaded lower edge
	draw_rect(Rect2(at - Vector2(1, 1) * p, Vector2(w, 0) + Vector2(2, 6) * p), Color("120a1c"))
	draw_rect(Rect2(at, Vector2(w, 4 * p)), Color("0b2a1a"))
	var low := part < 0.3 and int(Time.get_ticks_msec() / 150) % 2 == 0 # flickers red when nearly beaten
	draw_rect(Rect2(at, Vector2(floorf(w * lag / p) * p, 4 * p)), Color("f4f1c9"))
	draw_rect(Rect2(at, Vector2(floorf(w * part / p) * p, 4 * p)), Color("c8323c") if low else Color("1fae4f"))
	draw_rect(Rect2(at, Vector2(floorf(w * part / p) * p, p)), Color("ff8a80") if low else Color("7dffa0")) # highlight row
	draw_rect(Rect2(at + Vector2(0, 3 * p), Vector2(floorf(w * part / p) * p, p)), Color("7a1620") if low else Color("0f7a3a")) # shadow row
	for i in range(1, 10):
		draw_rect(Rect2(at + Vector2(floorf(w * i / 10 / p) * p, 0), Vector2(p, 4 * p)), Color("120a1c"))
	for side in [-1.0, 1.0]: # a horn curling up from each end
		Data.draw_horn(self, at + Vector2(-3 * p if side < 0 else w + 3 * p, 5 * p), side, p)
	draw_rect(Rect2(at + Vector2(w / 2 - 3 * p, -3 * p), Vector2(6, 3) * p), Color("120a1c")) # centre gem
	draw_rect(Rect2(at + Vector2(w / 2 - 2 * p, -3 * p), Vector2(4, 2) * p), Color("1fae4f"))
	draw_rect(Rect2(at + Vector2(w / 2 - 2 * p, -3 * p), Vector2(2, 1) * p), Color("7dffa0"))
	var face: Texture2D = combat.art(Data.LOKI) # his head from the front-facing frame, then his name in pixels
	var left := roundf(size.x / 2 - (48 + 12 + NAME[0].length() * p) / 2)
	draw_texture_rect_region(face, Rect2(left, at.y - 54, 48, 42), Rect2(120, 6, 48, 42))
	for y in NAME.size():
		for x in NAME[y].length():
			if NAME[y][x] == "#":
				var cell := Vector2(left + 60 + x * p, at.y - 36 + y * p)
				draw_rect(Rect2(cell + Vector2(p, p), Vector2(p, p)), Color("0f7a3a")) # emerald drop shadow
				draw_rect(Rect2(cell, Vector2(p, p)), Color("fff3b0") if y == 0 else Data.GOLD if y < 4 else Color("9c6b12"))


func draw_taunt(size: Vector2) -> void: # the fight is held still under letterbox bars while Loki's line types out
	var bars := 64 * minf(game.scene / 0.3, 1)
	draw_rect(Rect2(0, 0, size.x, bars), Color.BLACK)
	draw_rect(Rect2(0, size.y - bars, size.x, bars), Color.BLACK)
	var r := Rect2(size.x / 2 - 390, 184, 780, 150) # under his health bar, clear of everyone standing on the stage
	box(r)
	draw_texture_rect_region(combat.art(Data.LOKI), Rect2(r.position + Vector2(30, 33), Vector2(96, 84)), Rect2(120, 6, 48, 42)) # his head, as on his health bar
	text(r.position + Vector2(150, 48), "LOKI", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Data.GOLD)
	text(r.position + Vector2(150, 78), Data.TAUNT.left(int(game.scene * 30)), HORIZONTAL_ALIGNMENT_LEFT, 590, 20)
	text(r.position + Vector2(0, r.size.y - 16), "ENTER", HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 30, 12, Color(1, 1, 1, 0.5))


func draw_fallen(size: Vector2) -> void: # beaten by Loki: GAME OVER slams in over the frozen fight, and only the main menu is offered
	var slam := 1 + 2.5 * pow(1 - minf(game.scene / 0.35, 1), 3) # starts huge, lands at full size
	var show := clampf((game.scene - 0.6) / 0.6, 0, 1) # then the rest fades in
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 400.0)
	var center := HORIZONTAL_ALIGNMENT_CENTER
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0, 0.02, 0.82 * minf(game.scene / 0.35, 1)))
	draw_set_transform(Vector2(size.x / 2, size.y * 0.42), 0, Vector2(slam, slam))
	draw_string_outline(font, Vector2(-600, 10), "GAME OVER", center, 1200, 120, 16, Color("120a1c"))
	draw_string(font, Vector2(-594, 18), "GAME OVER", center, 1200, 120, Color("5a0a14")) # a deep red shadow under crimson that slowly pulses
	draw_string(font, Vector2(-600, 10), "GAME OVER", center, 1200, 120, Color("c8323c").lerp(Color("ff5a5a"), beat))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(size.x / 2 - 210 * show, size.y * 0.42 + 40, 420 * show, 4), Data.GOLD)
	text(Vector2(0, size.y * 0.42 + 84), "Loki permits no rebirth. The timeline ends here.", center, size.x, 20, Color(1, 0.95, 0.75, show))
	draw_summary(Vector2(size.x / 2, size.y * 0.42 + 124), Color(1, 1, 1, show))
	var r := main_rect()
	var fade := Color(1, 1, 1, show)
	draw_button(r, "Main Menu", 1 if r.has_point(get_global_mouse_position()) else 0, fade, fade)


func draw_shift(size: Vector2) -> void: # a rift irises shut on the player, the destination is named in the dark, then it opens on the new world
	var closed := 1 - absf(game.shift - Data.SHIFT) / Data.SHIFT # 0 open .. 1 shut .. 0 open
	var hole := (1 - ease(closed, 0.5)) * size.length() * 0.6
	var to: Dictionary = Data.UNIVERSES[3 if game.dest < 0 else game.dest]
	rift_static(Color(to.col, 0.35 * closed), game.shift)
	iris(combat.pos - Vector2(combat.cam, 0), hole, to.col, game.shift)
	if closed > 0.55:
		var fade := clampf((closed - 0.55) / 0.2, 0, 1)
		text(Vector2(0, size.y / 2 - 30), "THE TIMELINE COLLAPSES" if game.dest < 0 else "REBIRTH", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color(1, 1, 1, fade * 0.8))
		text(Vector2(0, size.y / 2 + 24), to.name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 48, Color(to.col, fade))


func draw_menu(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.7))
	var top := menu_rect(0).position
	box(Rect2(top.x - 48, top.y - 96, 384, 96 + Data.MENU.size() * 80 + 64), 4.0)
	draw_texture_rect(header, Rect2(size.x / 2 - 144, top.y - 122, 288, 96), false)
	text(Vector2(0, top.y - 66), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, size.x, 22)
	for i in Data.MENU.size():
		var lit: bool = i == game.menu
		draw_button(menu_rect(i), Data.MENU[i], 1 if lit else 3, Color.WHITE if lit else Color(1, 1, 1, 0.75))
	var keys := "%s/%s move  ·  %s/%s jump  ·  mouse aim  ·  click shoot  ·  ESC resume" % [combat.key_name("left"), combat.key_name("right"), combat.key_name("jump"), combat.key_name("jump2")]
	text(Vector2(0, top.y + Data.MENU.size() * 80 + 22), keys, HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(1, 1, 1, 0.7))
	draw_loadout_panel(Vector2(size.x / 2 + 216, top.y - 96))


func draw_loadout_panel(at: Vector2) -> void: # beside the pause menu: every upgrade you hold, and the name of the one under the mouse
	var rows := maxi(ceili(game.loadout.size() / float(LOADOUT_ROW)), 1)
	var r := Rect2(at, Vector2(24 * 2 + LOADOUT_ROW * CELL, 56 + rows * CELL + 52))
	box(r, 4.0)
	text(Vector2(r.position.x, r.position.y + 36), "LOADOUT", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18)
	var cells := loadout_cells(at + Vector2(24, 56), LOADOUT_ROW)
	var note := "point at one for its name" if cells else "no upgrades yet"
	var tone := Color(1, 1, 1, 0.6)
	for c in cells:
		if c[0].has_point(get_global_mouse_position()):
			note = "%s  ·  Lv %d" % [c[1], game.loadout[c[1]]]
			tone = Color.GOLD
	text(Vector2(r.position.x, r.end.y - 20), note, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, tone)


func loadout_cells(at: Vector2, per_row: int, tone := Color.WHITE) -> Array: # draws your upgrades as a grid of panes with their levels; returns [rect, name] for each
	var cells := []
	for name in game.loadout:
		var i := cells.size()
		var cell := Rect2(at + Vector2(i % per_row, i / per_row) * CELL, Vector2(CELL - 4, CELL - 4))
		draw_texture_rect_region(slot, cell, Rect2(0, 0, 32, 32), tone)
		icon(name, cell.position + Vector2(10, 8), 16, 2, tone)
		text(cell.position + Vector2(0, cell.size.y - 2), str(game.loadout[name]), HORIZONTAL_ALIGNMENT_RIGHT, cell.size.x - 4, 13, Color(Color.GOLD, tone.a))
		cells.append([cell, name])
	return cells


func draw_summary(top: Vector2, tone: Color) -> void: # how the run went, centred under top: numbers, the universes crossed, then the loadout
	var t: Dictionary = game.tally
	var center := HORIZONTAL_ALIGNMENT_CENTER
	var size := get_viewport_rect().size
	var line := "TIME %d:%02d   ·   ROUNDS %d   ·   KILLS %d   ·   DAMAGE %d   ·   PARADOX %d" % [int(t.time) / 60, int(t.time) % 60, game.waves, t.kills, roundi(t.damage), game.paradox]
	text(Vector2(0, top.y), line, center, size.x, 16, Color(Color.GOLD, tone.a))
	text(Vector2(0, top.y + 26), "  >  ".join(t.worlds), center, size.x, 13, Color(1, 1, 1, 0.75 * tone.a))
	var per_row := mini(game.loadout.size(), 14)
	loadout_cells(Vector2(top.x - per_row * CELL / 2.0, top.y + 40), maxi(per_row, 1), tone)
