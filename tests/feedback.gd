extends "res://tests/harness.gd"
## Run: Godot --headless --path . --script tests/feedback.gd
## 2.0 feedback: every weapon and ability has its own sound, rebinding keys, the run tally, damage numbers.


func run() -> void:
	load_game()
	var combat = game.get_node("Combat")
	var title = game.get_node("Title")
	var sfx = game.get_node("Sfx")
	check_sounds(sfx)
	check_rebinding(combat, title)
	check_tally(combat)
	check_toggles(title)
	finish()


func check_sounds(sfx) -> void:
	var missing := []
	for sound in Data.SFX:
		if sfx.clip(Data.SFX[sound][0]) == null and not Data.SFX_DIR % Data.SFX[sound][0] in missing:
			missing.append(Data.SFX_DIR % Data.SFX[sound][0])
	check(missing.is_empty(), "every sound's clip is in the project, missing: %s" % ", ".join(missing))
	var weapons := ["gun", "crossbow", "cannon", "charge", "beam", "nova", "grenade", "blink", "chrono", "hack"] + Data.MELEE.keys()
	for a in Data.ABILITIES: # the Spell Book's are its charge and its beam
		check(Data.SFX.has("beam" if a[0] == "gauntlet" else a[0]), "ability %s has a sound" % a[1])
	var heard := {}
	for w in weapons:
		check(Data.SFX.has(w), "%s has a sound" % w)
		var voice: String = "%s@%s" % [Data.SFX[w][0], Data.SFX[w][3]] if Data.SFX.has(w) else w
		check(not heard.has(voice), "%s sounds different from %s" % [w, heard.get(voice, "")])
		heard[voice] = w
	sfx.play("gun")
	check(sfx.voices.any(func(v): return v.playing), "firing the gun starts a sound")


func check_rebinding(combat, title) -> void:
	var blink := -1
	for i in Data.BINDS.size():
		if Data.BINDS[i][0] == "blink":
			blink = i
	title.rebind(blink, KEY_G)
	check(combat.keys.blink == KEY_G, "Blink is rebound to G")
	title.rebind(blink, KEY_Q) # Grenades' key: the two swap
	check(combat.keys.blink == KEY_Q and combat.keys.grenade == KEY_G, "taking another bind's key swaps them")
	var saved := ConfigFile.new()
	saved.load(Data.SETTINGS)
	check(saved.get_value("keys", "blink", 0) == KEY_Q, "rebinds are saved")
	check(combat.key_name("chrono") == "SHIFT", "key names read as the HUD shows them")
	for b in Data.BINDS: # leave the settings file as the defaults
		combat.keys[b[0]] = b[2]
	title.save()


func check_tally(combat) -> void:
	game.new_run(false, 0)
	game.start_wave()
	check(game.tally.kills == 0 and game.tally.worlds == ["MEDIEVAL"], "a new run starts a fresh tally in its universe")
	var e: Dictionary = combat.enemies[0]
	combat.hit(e, e.hp + 10)
	check(combat.pops.size() == 1 and game.tally.damage > 0, "a hit shows a damage number and counts its damage")
	combat.reap_dead()
	check(game.tally.kills == 1, "a kill is counted")
	combat.clear()
	check(combat.pops.is_empty(), "clearing the stage clears damage numbers")
	game.new_run(false, 1)
	check(game.tally.kills == 0 and game.tally.worlds == ["CYBERPUNK"], "a new run resets the tally")


func check_toggles(title) -> void:
	var shake: bool = game.shaking
	title.flip(1)
	check(game.shaking != shake, "the Screen Shake toggle switches shake")
	title.flip(1)
