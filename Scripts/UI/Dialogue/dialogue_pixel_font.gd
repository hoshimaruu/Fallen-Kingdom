extends RefCounted
## Original 5x7 grid lettering reused from the menu popup for dialogue. No third-party font files.
## Rows are five-bit masks, with the high bit at the left.
const GLYPHS := {
	"A": [14,17,17,31,17,17,17], "B": [30,17,17,30,17,17,30],
	"C": [14,17,16,16,16,17,14], "D": [30,17,17,17,17,17,30],
	"E": [31,16,16,30,16,16,31], "F": [31,16,16,30,16,16,16],
	"G": [14,17,16,23,17,17,15], "H": [17,17,17,31,17,17,17],
	"I": [14,4,4,4,4,4,14], "J": [7,2,2,2,18,18,12],
	"K": [17,18,20,24,20,18,17], "L": [16,16,16,16,16,16,31],
	"M": [17,27,21,21,17,17,17], "N": [17,25,21,19,17,17,17],
	"O": [14,17,17,17,17,17,14], "P": [30,17,17,30,16,16,16],
	"Q": [14,17,17,17,21,18,13], "R": [30,17,17,30,20,18,17],
	"S": [15,16,16,14,1,1,30], "T": [31,4,4,4,4,4,4],
	"U": [17,17,17,17,17,17,14], "V": [17,17,17,17,17,10,4],
	"W": [17,17,17,21,21,27,17], "X": [17,17,10,4,10,17,17],
	"Y": [17,17,10,4,4,4,4], "Z": [31,1,2,4,8,16,31],
	"a": [0,0,14,1,15,17,15], "b": [16,16,30,17,17,17,30],
	"c": [0,0,14,17,16,17,14], "d": [1,1,15,17,17,17,15],
	"e": [0,0,14,17,31,16,14], "f": [6,9,8,28,8,8,8],
	"g": [0,0,15,17,15,1,14], "h": [16,16,30,17,17,17,17],
	"i": [4,0,12,4,4,4,14], "j": [2,0,6,2,2,18,12],
	"k": [16,16,18,20,24,20,18], "l": [12,4,4,4,4,4,14],
	"m": [0,0,26,21,21,21,21], "n": [0,0,30,17,17,17,17],
	"o": [0,0,14,17,17,17,14], "p": [0,0,30,17,30,16,16],
	"q": [0,0,15,17,15,1,1], "r": [0,0,22,25,16,16,16],
	"s": [0,0,15,16,14,1,30], "t": [8,8,30,8,8,9,6],
	"u": [0,0,17,17,17,17,15], "v": [0,0,17,17,17,10,4],
	"w": [0,0,17,17,21,21,10], "x": [0,0,17,10,4,10,17],
	"y": [0,0,17,17,15,1,14], "z": [0,0,31,2,4,8,31],
	"0": [14,17,19,21,25,17,14], "1": [4,12,4,4,4,4,14],
	"2": [14,17,1,2,4,8,31], "3": [30,1,1,14,1,1,30],
	"4": [2,6,10,18,31,2,2], "5": [31,16,16,30,1,1,30],
	"6": [14,16,16,30,17,17,14], "7": [31,1,2,4,8,8,8],
	"8": [14,17,17,14,17,17,14], "9": [14,17,17,15,1,1,14],
	" ": [0,0,0,0,0,0,0], "_": [0,0,0,0,0,0,31],
	"-": [0,0,0,31,0,0,0], "—": [0,0,0,31,0,0,0], ".": [0,0,0,0,0,0,4], "…": [0,0,0,0,0,0,21],
	",": [0,0,0,0,0,4,8], "?": [14,17,1,2,4,0,4],
	"!": [4,4,4,4,4,0,4], "'": [4,4,8,0,0,0,0],
	"/": [1,1,2,4,8,16,16],
	":": [0,4,0,0,4,0,0], ";": [0,4,0,0,4,4,8],
}

static func create_font() -> Font:
	var font := FontFile.new()
	font.font_name = "Fallen Kingdom Grid"
	font.fixed_size = 8
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.modulate_color_glyphs = true
	font.allow_system_fallback = false
	font.oversampling = 1.0
	font.set_cache_ascent(0, 8, 7.0)
	font.set_cache_descent(0, 8, 1.0)
	font.set_cache_scale(0, 8, 1.0)
	var atlas := Image.create_empty(16 * 8, 5 * 9, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(1, 1, 1, 0))
	var glyph_size := Vector2i(8, 0)
	var index := 0
	for character: String in GLYPHS:
		var origin := Vector2i((index % 16) * 8, floori(float(index) / 16.0) * 9)
		var rows: Array = GLYPHS[character]
		for y in range(7):
			for x in range(5):
				if int(rows[y]) & (1 << (4 - x)):
					atlas.set_pixel(origin.x + x, origin.y + y, Color.WHITE)
		var code := character.unicode_at(0)
		font.set_glyph_advance(0, 8, code, Vector2(6, 0))
		font.set_glyph_offset(0, glyph_size, code, Vector2(0, -7))
		font.set_glyph_size(0, glyph_size, code, Vector2(5, 7))
		font.set_glyph_uv_rect(0, glyph_size, code, Rect2(Vector2(origin), Vector2(5, 7)))
		font.set_glyph_texture_idx(0, glyph_size, code, 0)
		index += 1
	font.set_texture_image(0, glyph_size, 0, atlas)
	# Keep native input usable if an engine build cannot initialize bitmap glyphs.
	if not font.has_char(65) or font.get_string_size("Kharon", HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x <= 0:
		return ThemeDB.fallback_font
	return font
