extends RefCounted
## Plain-language mechanics glossary. Values mirror the current pawn and settlement rules.

static func get_attribute_entries() -> Array[Dictionary]:
	return [
		{"name":"Might","key":"might","description":"Physical force. In M4 it strengthens intimidation (+0.8 pressure per point). It will become a major combat and labor attribute when those systems arrive."},
		{"name":"Agility","key":"agility","description":"Movement speed. Each point above 4 increases the sire's movement speed by 5.5%. It also influences future combat and escape checks."},
		{"name":"Endurance","key":"endurance","description":"Vitality. Each point contributes 10 maximum health. Each automatic Endurance awakening adds another 10 maximum health. Crypt rest restores 0.10 health per in-game minute."},
		{"name":"Presence","key":"presence","description":"Supernatural bearing. It increases intimidation pressure (+1.4 per point) and is the strongest attribute in enthrallment attempts (+7 influence per point)."},
		{"name":"Will","key":"will","description":"Inner discipline. It adds +1 influence to enthrallment attempts and is important for resisting mental or supernatural pressure in future systems."},
		{"name":"Stealth","key":"stealth","description":"Concealment. Higher Stealth reduces how quickly nearby villagers become suspicious and adds +0.8 influence to enthrallment attempts."}
	]

static func get_power_entries() -> Array[Dictionary]:
	return [
		{"key":"ferox_surge","name":"Predator's Surge","bloodline":"Ferox","description":"Increases movement speed to 1.75× for 30 in-game minutes. Cooldown: 90 in-game minutes."},
		{"key":"ferox_apex","name":"Apex Hunt","bloodline":"Ferox","description":"Increases movement speed to 2.25× for 75 in-game minutes. Cooldown: 90 in-game minutes."},
		{"key":"ferox_ironhide","name":"Ironhide","bloodline":"Ferox","description":"Temporarily adds 3 Endurance for 90 in-game minutes and restores up to 22 health. Cooldown: 90 in-game minutes."},
		{"key":"sovereign_presence","name":"Imperious Bearing","bloodline":"Sovereign","description":"Adds 4 Presence for 90 in-game minutes, improving intimidation and enthrallment influence. Cooldown: 90 in-game minutes."},
		{"key":"sovereign_writ","name":"Voice of the Throne","bloodline":"Sovereign","description":"Adds 12 Presence for 60 in-game minutes. Cooldown: 90 in-game minutes."},
		{"key":"sovereign_crown","name":"Crown of Command","bloodline":"Sovereign","description":"Adds 8 Presence for 180 in-game minutes. Cooldown: 90 in-game minutes."},
		{"key":"sanguine_mend","name":"Blood Mend","bloodline":"Sanguine","description":"Consumes 15 stored blood and restores up to 26 health. Cooldown: 90 in-game minutes."},
		{"key":"sanguine_renewal","name":"Crimson Renewal","bloodline":"Sanguine","description":"Consumes 15 stored blood and restores up to 52 health. Cooldown: 90 in-game minutes."},
		{"key":"sanguine_tide","name":"Blood Tide","bloodline":"Sanguine","description":"Consumes 15 stored blood and reduces hunger by 72 points. Cooldown: 90 in-game minutes."},
		{"key":"veil_step","name":"Umbral Step","bloodline":"Veilborn","description":"Moves 3 tiles (96 pixels) in the direction you are facing, if the path is clear. Cooldown: 90 in-game minutes."},
		{"key":"veil_mist","name":"Mist Passage","bloodline":"Veilborn","description":"Moves 8 tiles (256 pixels) in the direction you are facing, if the path is clear. Cooldown: 90 in-game minutes."},
		{"key":"veil_wraith","name":"Wraith Form","bloodline":"Veilborn","description":"Moves 11 tiles (352 pixels) if the path is clear, then adds 5 Stealth for 60 in-game minutes. Cooldown: 90 in-game minutes."},
		{"key":"eclipsed_vigil","name":"Long Vigil","bloodline":"Eclipsed","description":"Reduces hunger gain to 35% of normal for 120 in-game minutes and restores up to 8 health. Cooldown: 90 in-game minutes."},
		{"key":"eclipsed_dawn","name":"Dawn-Treader","bloodline":"Eclipsed","description":"Reduces sunlight damage to 20% of normal for 120 in-game minutes. Cooldown: 90 in-game minutes."},
		{"key":"eclipsed_stillness","name":"Stillness Beyond Sleep","bloodline":"Eclipsed","description":"Reduces hunger gain to 20% of normal for 180 in-game minutes and restores up to 24 health. Cooldown: 90 in-game minutes."}
	]
