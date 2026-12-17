class_name SellVeinQuoteModal
extends RefCounted

# Every faction's offer for one player vein, plus Soho's once unlocked. Picking a buyer and confirming
# are separate taps: losing a vein is never one tap.


const SOHO_ID := "soho"


static func build(container: VBoxContainer, data: Dictionary) -> void:
	var vein_id: String = data["veinId"]
	var selected: String = data.get("factionId", "")
	var vein: Variant = Cultivating.find_vein(vein_id)
	if vein == null:
		Modal.close()
		return
	var ore: Dictionary = GameData.ORE_TYPES[vein["oreType"]]

	container.add_child(UI.heading("Sell this vein?"))
	container.add_child(UI.symbol_row([{ "symbol": ore["symbol"], "fallback": SymbolGlyph.ore_fallback(vein["oreType"]) }, "%s vein. Who's buying?" % ore["name"]]))
	var can_confirm := false
	for offer in VeinTrade.buyer_quotes(vein):
		var faction_id: String = offer["factionId"]
		var chosen: bool = faction_id == selected and offer["canBuy"]
		can_confirm = can_confirm or chosen
		var text := "%s%s — £%d" % ["✓ " if chosen else "", GameData.FACTIONS[faction_id]["shortName"], offer["price"]]
		container.add_child(MapCardStyle.action_button(text, func(): Modal.set_data("factionId", faction_id), not offer["canBuy"], "" if offer["canBuy"] else VeinTrade.AT_WAR_REASON))
	if Soho.is_unlocked():
		var has_buyer := VeinTrade.soho_buyer(vein) != ""
		var chosen: bool = selected == SOHO_ID and has_buyer
		can_confirm = can_confirm or chosen
		# PROSE-REVIEW: Soho row.
		var text := "%sSoho, no names — £%d" % ["✓ " if chosen else "", VeinTrade.soho_quote(vein)]
		container.add_child(MapCardStyle.action_button(text, func(): Modal.set_data("factionId", SOHO_ID), not has_buyer, "" if has_buyer else VeinTrade.SOHO_NO_BUYER_REASON))
	container.add_child(UI.muted_label("It stops being yours. Someone else's line, someone else's cut, from here on."))
	container.add_child(MapCardStyle.footer([
		MapCardStyle.text_button("Cancel", func(): Modal.close()),
		MapCardStyle.text_button("Confirm sale", func(): _confirm(vein_id, selected), not can_confirm),
	]))


static func _confirm(vein_id: String, faction_id: String) -> void:
	if faction_id == SOHO_ID:
		VeinTrade.sell_through_soho(vein_id)
	else:
		VeinTrade.sell_to_faction(vein_id, faction_id)
	Modal.close()
