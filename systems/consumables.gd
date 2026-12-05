class_name Consumables
extends RefCounted

# The two out-of-combat healing uses: healingSalve (a 2-day heal-over-time
# timer TimeSystem.daily_tick() ticks down) and healingBurst (an instant
# heal). Both draw shared then stash stock.


# Refreshes rather than stacks: using a second salve while one is already
# active resets the timer to 2 days at the new activation's daily amount.
static func use_healing_salve(tier: int = 0) -> Dictionary:
	if Stash.player_item_qty("healingSalve") <= 0:
		return { "ok": false, "reason": "No healing salve." }
	return apply_healing_salve(Crafting.use_one("healingSalve", tier))


# Starts the salve heal-over-time at `power` HP a day, drawing no stock (a Dial
# cast pays its own way).
static func apply_healing_salve(power: int) -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	player["healingSalveDaysLeft"] = 2
	player["healingSalveDailyAmount"] = power
	# PROSE-REVIEW: new salve-activation notification, drafted against CONTENT-GUIDE.md's tone bible.
	Notify.push("Salve applied. Healing %s HP a day for 2 days." % str(power), Notify.CATEGORY_SUCCESS)
	EventBus.mark_changed()
	return { "ok": true }


# Out of combat (a fight's items play through its loadout, R§3.7b): heals
# the player off shared inventory.
static func use_healing_burst(tier: int = 0) -> Dictionary:
	if Stash.player_item_qty("healingBurst") <= 0:
		return { "ok": false, "reason": "No healing burst." }
	return apply_healing_burst(Crafting.use_one("healingBurst", tier))


# Heals the player `power` HP, drawing no stock.
static func apply_healing_burst(power: int) -> Dictionary:
	var player: Dictionary = GameState.state["player"]
	var old_hp: int = player["hp"]
	player["hp"] = mini(player["hp"] + power, player["hpMax"])
	var healed: int = player["hp"] - old_hp
	# PROSE-REVIEW: new healing-burst result line, drafted against CONTENT-GUIDE.md's tone bible.
	Notify.push("You down a healing burst — +%d HP. %d/%d HP." % [healed, player["hp"], player["hpMax"]], Notify.CATEGORY_SUCCESS)
	EventBus.mark_changed()
	return { "ok": true }
