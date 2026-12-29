extends SceneTree
## Packs the light of the five film looks of floor two for the graphics card: `assets/floor_two/real/looks_<layer>.res`, and `looks.res`, which says what
## `FloorTwoLooks` wants to know: on which layer the light of a page begins, the colours of the materials, and whatever shines in a look besides the lamps.
##
##   godot --path . --script res://tools/build_floor_two_looks.gd -- packs=DIR,DIR from=DIR looks=DIR [only=pages|words]
##
## `packs` in the order `build_floor_two_models.gd` was given them; `from` holds the pages of `looks_light.py`, `looks` what `looks.py` wrote.
## Most of a page is empty: afterwards `cut_light_pages.gd` keeps what is not, and only that goes into the game.

const TO := "res://assets/floor_two/real/"
const LOOKS: PackedStringArray = ["wes", "ret", "sub", "pt", "ds"]
const WIDE := 2048
const HIGH := 1024


func _initialize() -> void:
	var said := {}
	for argument in OS.get_cmdline_user_args():
		var at := argument.find("=")
		said[argument.left(at)] = argument.substr(at + 1)
	var first := PackedInt32Array()
	var layers := 0
	for pack: String in str(said["packs"]).split(","):
		var level: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(pack.path_join("level.json")))
		var bake := pack.get_file().replace("pack_", "bake_")
		for page in int(level["pages"]):
			var files := Array(LOOKS).map(func(look: String) -> String: return str(said["from"]).path_join("%s_p%d_%s.bin" % [bake, page, look]))
			if not files.all(func(file: String) -> bool: return FileAccess.file_exists(file)):
				first.append(0)
				continue
			first.append(layers + 1)
			for file: String in files:
				if said.get("only", "pages") == "pages" and _is_new(file, layers):
					var image := Image.create_from_data(WIDE, HIGH, false, Image.FORMAT_RGBE9995, FileAccess.get_file_as_bytes(file))
					image.convert(Image.FORMAT_RGBH)
					image.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
					image.set_meta("made_of", file.get_file())
					_keep(image, TO + "looks_%d.res" % layers)
				layers += 1
	var after := layers
	while FileAccess.file_exists(TO + "looks_%d.res" % after):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TO + "looks_%d.res" % after))
		after += 1
	var words := Resource.new()
	words.set_meta("pages", first)
	var looks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(said["looks"]).path_join("looks.json")))
	var dyes := {}
	for base: String in looks["ref"]:
		var row := PackedVector4Array()
		for look in LOOKS:
			var rgb: Variant = looks["dyes"][look].get(looks["like"].get(base, base))
			row.append(Vector4.ZERO if rgb == null else Vector4(rgb[0], rgb[1], rgb[2], 1.0))
		dyes[base] = [float(looks["ref"][base]), row]
	words.set_meta("dyes", dyes)
	var shines := {}
	for one: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(str(said["looks"]).path_join("emitters.json"))):
		var numbers := PackedFloat32Array()
		for key: String in ["at", "facing", "up", "light"]:
			for number: float in one[key]:
				numbers.append(number)
		numbers.append_array([one["w"], one["h"]])
		shines.get_or_add(one["look"], []).append([one["name"], numbers])
	words.set_meta("shines", shines)
	_keep(words, TO + "looks.res")
	print(layers, " layers for ", first)
	quit()


func _is_new(file: String, layer: int) -> bool:
	var kept := TO + "looks_%d.res" % layer
	if not FileAccess.file_exists(kept) or FileAccess.get_modified_time(kept) < FileAccess.get_modified_time(file):
		return true
	return (load(kept) as Image).get_meta("made_of", "") != file.get_file()


func _keep(resource: Resource, path: String) -> void:
	var err := ResourceSaver.save(resource, path, ResourceSaver.FLAG_COMPRESS)
	if err != OK:
		push_error("cannot save %s: %d" % [path, err])
