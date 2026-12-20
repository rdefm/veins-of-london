class_name ContractCard
extends PanelContainer

# A Sales contract card: `body` holds the screen's content, beside ▲▼ buttons
# that move the contract past its neighbour in the delivery order.

const ContractsSystem := preload("res://systems/contracts.gd")
const ARROW_SIZE := Vector2(40, 40)

var body: VBoxContainer


# up_to / down_to are delivery-order positions; -1 disables that arrow.
func configure(contract_id: String, up_to: int, down_to: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	var row := UI.hbox(8)
	add_child(row)
	body = UI.vbox(3)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	var arrows := UI.vbox(4)
	row.add_child(arrows)
	arrows.add_child(_arrow("MoveUp", "▲", contract_id, up_to))
	arrows.add_child(_arrow("MoveDown", "▼", contract_id, down_to))


func _arrow(node_name: String, glyph: String, contract_id: String, destination: int) -> Button:
	var button := UI.button(glyph, func(): ContractsSystem.reorder(contract_id, destination))
	button.name = node_name
	button.custom_minimum_size = ARROW_SIZE
	button.disabled = destination < 0
	return button
