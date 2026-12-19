# The proposal sheet's price bar: green up to `sure`, amber to `top`, red past
# it, with a pin at the player's price. Presentation only.
class_name PriceMeter
extends Control

const HEIGHT := 46.0
const BAR_TOP := 18.0
const PIN_FONT := 10
# PROSE-REVIEW: the pin label.
const PIN_TEXT := "You £%d"
const GREEN := Color(0.298, 0.686, 0.416, 0.4)
const AMBER := Color(0.878, 0.627, 0.188, 0.55)
const RED := Color(0.851, 0.271, 0.247, 0.35)
const PAPER := Color("#fbfaf6")

var low := 0.0
var high := 1.0
var sure := 0.0
var top := 0.0
var price := 0


func _init() -> void:
	custom_minimum_size.y = HEIGHT


# 0-1 position of a value along the bar.
func fraction(value: float) -> float:
	return clampf((value - low) / maxf(high - low, 1.0), 0.0, 1.0)


func _draw() -> void:
	var height := size.y - BAR_TOP
	var edges := [0.0, fraction(sure) * size.x, fraction(top) * size.x, size.x]
	var colours := [GREEN, AMBER, RED]
	for i in colours.size():
		draw_rect(Rect2(edges[i], BAR_TOP, edges[i + 1] - edges[i], height), colours[i])
	var x := fraction(float(price)) * size.x
	draw_rect(Rect2(x - 1.5, BAR_TOP - 5.0, 3.0, height + 5.0), PAPER)
	var font := get_theme_default_font()
	var text := PIN_TEXT % price
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PIN_FONT).x
	draw_string(font, Vector2(clampf(x - width / 2.0, 0.0, maxf(size.x - width, 0.0)), BAR_TOP - 8.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, PIN_FONT, PAPER)
