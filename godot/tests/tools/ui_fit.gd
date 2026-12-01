extends RefCounted
## Finds words, buttons and lists that run out of the box drawn round them (user, 30 Nov 2026: "content is going out of
## box, in most places"). A plate's rect is bigger than the stone you see: its iron frame and horns eat the edge. So
## each thing is held to its plate's clear middle (UiKit.safe_rect), and words are measured by their drawn letters, not
## their taller line boxes. `problems(root)` lists what's wrong in the nodes on show ([] = every box holds its content).
## Used by test_ui_fit.gd.

## How far past a box's clear middle still reads as inside it (px): letters' side bearings and half-pixel rounding.
const SLACK := 1.5
## Two lines of words may touch by this much before it counts as one over the other.
const OVERLAP := 2.0
## Oswald's capitals, as a share of the font size (the lowercase tails under the line, too).
const CAP := UiKit.CAP
const TAIL := 0.22
const TAILS := "gjpqy,;"


static func problems(root: Control) -> Array[String]:
	var found: Array[String] = []
	var inks: Array = []  # [Control, Rect2, box owner]
	_walk(root, found, inks)
	for i in inks.size():
		for j in range(i + 1, inks.size()):
			if inks[i][2] != inks[j][2]:
				continue
			var shared: Rect2 = (inks[i][1] as Rect2).intersection(inks[j][1])
			if shared.size.x > OVERLAP and shared.size.y > OVERLAP:
				found.append("%s over %s by %s" % [_who(inks[i][0]), _who(inks[j][0]), shared.size.round()])
	_crossings(root, found)
	return found


## Drawn buttons that run over one another, or over a plate they aren't part of.
static func _crossings(root: Control, found: Array[String]) -> void:
	var boxes: Array[Control] = []
	for node: Control in root.find_children("*", "Control", true, false):
		if node.is_visible_in_tree() and not node.is_queued_for_deletion() and clear_of(node).has_area() \
				and (node is Button or node.mouse_filter == Control.MOUSE_FILTER_IGNORE):
			boxes.append(node)
	for i in boxes.size():
		for j in range(i + 1, boxes.size()):
			var a := boxes[i]
			var b := boxes[j]
			if not (a is Button or b is Button) or a.is_ancestor_of(b) or b.is_ancestor_of(a):
				continue
			if _rect(a).encloses(_rect(b)) or _rect(b).encloses(_rect(a)):
				continue  # one is the other's backdrop
			var shared := _in_view(a, _rect(a)).intersection(_in_view(b, _rect(b)))
			if shared.size.x > OVERLAP and shared.size.y > OVERLAP:
				found.append("%s crosses %s by %s" % [_who(a), _who(b), shared.size.round()])


static func _walk(node: Node, found: Array[String], inks: Array) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node.is_queued_for_deletion():
		return
	if node is Control:
		var control := node as Control
		var ink := ink_of(control)
		if _in_view(control, ink).has_area():  # scrolled out of sight, a word is in nobody's way
			var box := _box_of(control, true)
			_hold(control, "words", ink, box, found)
			inks.append([control, _in_view(control, ink), box.get("owner")])
			# A one-line label with a set width that its words overrun (nothing clips them).
			if control is Label and (control as Label).autowrap_mode == TextServer.AUTOWRAP_OFF and (control as Label).clip_text:
				var full := _line_width(control as Label)
				if full > control.size.x + SLACK:
					found.append("%s cut off: %d px in %d" % [_who(control), full, control.size.x])
		# A see-through button over a whole tile draws no frame to hold.
		var clickable := control is Button and (control as Button).flat and (control as Button).text.is_empty()
		if not clickable and (control is BaseButton or control is LineEdit or control is ScrollContainer or control is ProgressBar):
			var needs := control.get_combined_minimum_size()
			if control is Button and not (control as Button).text.is_empty() and control.size.x < needs.x - SLACK:
				found.append("%s squeezed: needs %d px, has %d" % [_who(control), needs.x, control.size.x])
			_hold(control, "frame", _rect(control), _box_of(control, false), found)
		if control is Button and ink.has_area():
			for key: Node in control.get_children():  # a keycap at the chip's end (UiKit.keycap)
				if key is Control and (key as Control).visible and String(key.name).begins_with("Key"):
					var over := ink.intersection(_rect(key as Control))
					if over.size.x > SLACK:
						found.append("%s: its keycap covers %d px of it" % [_who(control), over.size.x])
	for child in node.get_children():
		_walk(child, found, inks)


static func _hold(control: Control, what: String, rect: Rect2, box: Dictionary, found: Array[String]) -> void:
	if box.is_empty():
		return
	var clear: Rect2 = box["rect"]
	var out := Vector4(clear.position.x - rect.position.x, clear.position.y - rect.position.y,
			rect.end.x - clear.end.x, rect.end.y - clear.end.y)
	var past: Array[String] = []
	for side: Array in [["left", out.x], ["top", out.y], ["right", out.z], ["bottom", out.w]]:
		if side[1] > SLACK:
			past.append("%s %.0f" % side)
	if not past.is_empty():
		found.append("%s: %s out of %s (%s)" % [_who(control), what, _who(box["owner"]), ", ".join(past)])


## The box `control` sits in: the nearest one drawn round it, as {"owner", "rect" (its clear middle)}. `own`: the
## control's own box counts (a button's words in the button). A list's rows may scroll out of its panel, so nothing
## inside a ScrollContainer answers for a box outside it ({}); the list itself does.
static func _box_of(control: Control, own: bool) -> Dictionary:
	var at: Node = control if own else control.get_parent()
	while at is Control:
		var clear := clear_of(at as Control)
		if clear.has_area():
			return {"owner": at, "rect": clear}
		if at is ScrollContainer or String(at.name).begins_with("Key"):
			return {}  # a keycap hangs where it likes (under a card): _walk checks it covers no words
		at = at.get_parent()
	return {}


## The clear middle of the box `control` draws, in screen px (no area: it draws none).
static func clear_of(control: Control) -> Rect2:
	for child in control.get_children():
		if child is CanvasItem and (child as CanvasItem).visible and child.has_meta(UiKit.SAFE):
			return _shown(control, UiKit.safe_rect(control.size, child.get_meta(UiKit.SAFE)))
	var style: StyleBox = null
	if control is PanelContainer or control is Panel:
		style = control.get_theme_stylebox("panel")
	elif control is Button and not (control as Button).flat:
		style = control.get_theme_stylebox("normal")
	if style == null or style is StyleBoxEmpty:
		return Rect2()
	if style.has_meta(UiKit.SAFE):
		return _shown(control, UiKit.safe_rect(control.size, style.get_meta(UiKit.SAFE)))
	if style is StyleBoxFlat:
		var flat := style as StyleBoxFlat
		if flat.bg_color.a < 0.1 and flat.get_border_width_min() == 0:
			return Rect2()  # nothing drawn all round (a tab's underline)
		return _shown(control, Rect2(Vector2.ZERO, control.size).grow(-float(flat.get_border_width_min())))
	return Rect2()


## Where `control`'s letters are drawn, in screen px.
static func ink_of(control: Control) -> Rect2:
	if control is Label:
		var label := control as Label
		if label.text.strip_edges().is_empty():
			return Rect2()
		var font := label.get_theme_font("font")
		var font_size := label.get_theme_font_size("font_size")
		var box := Rect2()
		for i in label.text.length():
			var letter := label.get_character_bounds(i)
			if letter.has_area() and not label.text[i] in [" ", "\n"]:
				box = box.merge(letter) if box.has_area() else letter
		if not box.has_area():
			return Rect2()
		if label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING or label.clip_text:
			box = box.intersection(Rect2(Vector2.ZERO, label.size))  # the letters past its edge aren't drawn
		return _shown(control, _letters(box, font, font_size, label.text))
	if control is Button and not (control as Button).text.is_empty():
		var button := control as Button
		var font := button.get_theme_font("font")
		var font_size := button.get_theme_font_size("font_size")
		var line := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var style := button.get_theme_stylebox("normal")
		var left := style.get_margin(SIDE_LEFT)
		var room := button.size.x - left - style.get_margin(SIDE_RIGHT)
		var icon: int = (button.get_theme_constant("icon_max_width") + button.get_theme_constant("h_separation")) if button.icon != null else 0
		var x: float = left + icon + maxf(room - icon - line.x, 0.0) * float([0.0, 0.5, 1.0][mini(button.alignment, 2)])
		var top := style.get_margin(SIDE_TOP)
		var tall := button.size.y - top - style.get_margin(SIDE_BOTTOM)
		return _shown(control, _letters(Rect2(Vector2(x, top + (tall - line.y) * 0.5), line), font, font_size, button.text))
	return Rect2()


## A line box cut down to its letters: from the capitals' tops to the last line's foot (or its tails).
static func _letters(box: Rect2, font: Font, font_size: int, text: String) -> Rect2:
	var head := font.get_ascent(font_size) - font_size * CAP
	var tail := 0.0
	for letter in TAILS:
		if text.contains(letter):
			tail = font_size * TAIL
	var foot := font.get_descent(font_size) - tail
	return Rect2(box.position + Vector2(0, head), box.size - Vector2(0, head + foot))


## The part of `rect` that a ScrollContainer round `control` leaves in sight.
static func _in_view(control: Control, rect: Rect2) -> Rect2:
	var node := control.get_parent()
	while node is Control:
		if node is ScrollContainer:
			rect = rect.intersection(_rect(node as Control))
		node = node.get_parent()
	return rect


static func _line_width(label: Label) -> float:
	return label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			label.get_theme_font_size("font_size")).x


static func _rect(control: Control) -> Rect2:
	return _shown(control, Rect2(Vector2.ZERO, control.size))


## Laid out, not mid-animation: a press or a heartbeat scales a whole plate, so `rect` goes to the screen unscaled.
static func _shown(control: Control, rect: Rect2) -> Rect2:
	var at := Vector2.ZERO
	var node: Node = control
	while node is Control:
		at += (node as Control).position
		node = node.get_parent()
	return Rect2(at + rect.position, rect.size)


static func _who(node: Node) -> String:
	var words := ""
	if node is Label or node is Button:
		words = " \"%s\"" % String(node.get("text")).left(28).replace("\n", " ")
	var up := node.get_parent()
	return "%s/%s%s" % [up.name if up != null else &"", node.name, words]
