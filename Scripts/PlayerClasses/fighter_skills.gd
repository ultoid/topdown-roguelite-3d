class_name FighterSkills
extends RefCounted

static func execute(p: Node3D, skill_id: String, data: Dictionary, t_pos: Vector3, indicator: Node, cur_lvl: int, dmg: int, dur: float, aoe: float, roll_critical: Callable, el_multiplier: float):
	if skill_id == "cyclone_sweep":
		p.is_spinning = true
		p.is_running_from_double_tap = false
		p.spin_timer = dur
		p.max_spin_time = dur
		p.player_combat.start_cyclone_sweep(roll_critical)
		
		if is_instance_valid(p.spin_bar):
			p.spin_bar.queue_free()
			
		p.spin_bar = ProgressBar.new()
		p.spin_bar.min_value = 0
		p.spin_bar.max_value = p.max_spin_time
		p.spin_bar.value = p.max_spin_time
		p.spin_bar.show_percentage = false
		p.spin_bar.custom_minimum_size = Vector2(30, 4)
		p.spin_bar.position = Vector2(-15, 12)
		
		var sb_bg = StyleBoxFlat.new()
		sb_bg.bg_color = Color(0.2, 0.2, 0.2, 0.8)
		var sb_fg = StyleBoxFlat.new()
		sb_fg.bg_color = Color(1.0, 0.4, 0.0, 1.0)
		p.spin_bar.add_theme_stylebox_override("background", sb_bg)
		p.spin_bar.add_theme_stylebox_override("fill", sb_fg)
		p._get_hud_canvas().add_child(p.spin_bar)
		
	elif skill_id == "fatal_blow":
		p.player_combat.start_fatal_blow(p.physical_attack + dmg, roll_critical)

	elif skill_id == "impact_wave":
		p.player_combat.start_impact_wave(p.physical_attack + dmg, dur if dur > 0.0 else 3.0, roll_critical)

	elif skill_id == "fatal_smash":
		var smash_radius: float = float(aoe) if aoe > 0.0 else PlayerCombat.FATAL_SMASH_DEFAULT_RADIUS
		var skill_db = p.get_node_or_null("/root/SkillDB")
		var leap_range: float = PlayerCombat.FATAL_SMASH_LEAP_DISTANCE
		if skill_db:
			var db_range = skill_db.get_skill_val(skill_id, "ranges", cur_lvl)
			if float(db_range) > 0.0:
				leap_range = float(db_range)
		p.player_combat.start_fatal_smash(p.physical_attack + dmg, smash_radius, leap_range, roll_critical, t_pos, indicator)
		
	elif skill_id == "endure":
		p.player_combat.start_endure(dur)
		
	elif skill_id == "provoke":
		p.player_combat.start_provoke(aoe, dur)
		
	elif skill_id == "implosion":
		var pull_radius: float = float(aoe) if aoe > 0.0 else PlayerCombat.IMPLOSION_DEFAULT_RADIUS
		var stun_dur: float = float(dur) if dur > 0.0 else PlayerCombat.IMPLOSION_DEFAULT_STUN
		var cc_damage: int = int(p.physical_attack * 0.5) + dmg
		p.player_combat.start_implosion(cc_damage, pull_radius, stun_dur, roll_critical)
