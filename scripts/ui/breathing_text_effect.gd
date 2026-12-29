class_name BreathingTextEffect
extends RichTextEffect
## `[breathe]`: a word that grows and shrinks a little where it stands, like breath, to say that it waits for a
## click (the words the CRT lesson asks for, planner 2026-12-16). Only the drawing moves: the line keeps its layout and
## the word stays clickable where it stands. One label owns one of these and gives it its font size.

## How much larger the word is when it has breathed in, and how long one breath takes.
const GROWTH := 0.24
const SECONDS := 1.7
## The middle of a glyph above its baseline, as a share of the font size.
const MIDDLE := 0.36

var bbcode := "breathe"
var font_size := 16

## Each word by its first character and its line: from where to where it reached when it was last drawn (`left`,
## `right`), and the same for the drawing going on (`from`, `to`, begun at `time`).
var _words := {}


func _process_custom_fx(char_fx: CharFXTransform) -> bool:
	var at := char_fx.transform.origin
	var width := TextServerManager.get_primary_interface().font_get_glyph_advance(char_fx.font, font_size, char_fx.glyph_index).x
	var key := Vector2i(char_fx.range.x - char_fx.relative_index, roundi(at.y))
	var word: Dictionary = _words.get(key, {})
	if word.is_empty():
		word = {"left": at.x, "right": at.x + width, "from": at.x, "to": at.x + width, "time": char_fx.elapsed_time}
		_words[key] = word
	elif not is_equal_approx(word["time"], char_fx.elapsed_time):
		word["left"] = word["from"]
		word["right"] = word["to"]
		word["from"] = at.x
		word["to"] = at.x + width
		word["time"] = char_fx.elapsed_time
	word["from"] = minf(word["from"], at.x)
	word["to"] = maxf(word["to"], at.x + width)
	var middle := Vector2(_still_x(word["left"], word["right"]), at.y - font_size * MIDDLE)
	var grown := scale_at(char_fx.elapsed_time)
	char_fx.transform = Transform2D(0.0, Vector2.ONE * grown, 0.0, middle + (at - middle) * grown)
	return true


## Where along the line the word stands still while it grows: its own middle, or further left for a word at the line's
## beginning, whose first letter would otherwise be cut off by the edge of the label.
static func _still_x(left: float, right: float) -> float:
	return minf((left + right) * 0.5, left * (1.0 + GROWTH) / GROWTH)


## The word's size `seconds` into its breathing; it begins at its own size.
static func scale_at(seconds: float) -> float:
	return 1.0 + GROWTH * (0.5 - 0.5 * cos(TAU * seconds / SECONDS))
