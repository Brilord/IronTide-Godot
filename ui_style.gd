extends RefCounted
# Shared bridge and combat display palette.
const ICONS=preload("res://button_icons.gd")
const GOLD=Color("e9ca83")
const ICE=Color("c2e9ed")
const TEAL=Color("78c7d5")
const WHITE=Color("f2f6f8")
const DIM=Color("94aebd")
const INK=Color("0a1621")
const LINE=Color("395568")
const PANEL=Color("122636")

static func frame(fill: Color,border: Color,corner: int=6,edge: int=1) -> StyleBoxFlat:
 var skin=StyleBoxFlat.new()
 skin.bg_color=fill
 skin.border_color=border
 skin.set_border_width_all(edge)
 skin.set_corner_radius_all(corner)
 return skin

static func slab(parent: Node,area: Rect2,fill: Color,border: Color=LINE,corner: int=6) -> Panel:
 var box=Panel.new()
 box.position=area.position
 box.size=area.size
 box.mouse_filter=Control.MOUSE_FILTER_IGNORE
 box.add_theme_stylebox_override("panel",frame(fill,border,corner))
 parent.add_child(box)
 return box

# Fit short captions in their assigned width, with a readable lower bound.
# Multi-line paragraphs are sized and wrapped by their caller.
static func fit_caption(node: Label, width: float, default_size: int):
 if node.text.is_empty() or node.text.contains("\n"): return
 var font: Font=node.get_theme_font("font")
 var candidate: int=default_size
 while candidate>14 and font.get_string_size(node.text,HORIZONTAL_ALIGNMENT_LEFT,-1,candidate).x>width:
  candidate-=1
 node.add_theme_font_size_override("font_size",candidate)

static func label(parent: Node,text: String,area: Rect2,font_size: int,tint: Color=WHITE) -> Label:
 var node=Label.new()
 node.text=text
 node.position=area.position
 node.size=area.size
 node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 node.add_theme_font_size_override("font_size",font_size)
 node.add_theme_color_override("font_color",tint)
 parent.add_child(node)
 if area.size.y <= font_size*2: fit_caption(node,area.size.x,font_size)
 return node

static func action(b: Button,featured: bool=false,tactical: bool=false):
 b.add_theme_color_override("font_color",WHITE)
 b.add_theme_color_override("font_hover_color",Color.WHITE)
 b.add_theme_color_override("font_pressed_color",Color.WHITE)
 b.add_theme_color_override("font_disabled_color",Color("93a8b5"))
 b.add_theme_color_override("icon_disabled_color",Color(.74,.79,.82,.78))
 for state in ["normal","hover","pressed","hover_pressed","disabled"]:
  var fill=Color("183142") if not featured else Color("24495b")
  var edge=LINE if not featured else GOLD
  if state=="hover":
   fill=Color("254658")
   edge=TEAL
  elif state in ["pressed","hover_pressed"]:
   fill=Color("2e5565")
   edge=TEAL
  elif state=="disabled":
   fill=Color("102330")
   edge=Color("28404e")
  var skin=frame(fill,edge,4)
  skin.content_margin_left=6
  skin.content_margin_right=6
  skin.content_margin_top=4
  skin.content_margin_bottom=4
  if featured and state!="disabled": skin.border_width_left=3
  if not tactical and state=="normal":
   skin.shadow_color=Color(0.01,0.04,0.08,.40)
   skin.shadow_size=4
   skin.shadow_offset=Vector2(0,2)
  b.add_theme_stylebox_override(state,skin)

static func progress(node: ProgressBar,accent: Color=TEAL):
 node.add_theme_stylebox_override("background",frame(Color("0a1720"),Color("243c4a"),3))
 node.add_theme_stylebox_override("fill",frame(accent,accent,3))

# Keep text and its click box inside the requested rectangle, even in two-line cards.
static func touch_box(b: Button, place: Vector2, extent: Vector2):
 b.clip_text=true
 b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
 b.custom_minimum_size=extent
 b.position=place
 b.size=extent

# Compact controls use smaller inline icons; tall cards can stack icon and text.
static func pictogram(b: Button,key: String,stacked: bool=false,side: int=0):
 if key=="": return
 var above := stacked
 var compact := b.size.x<112.0 and not above
 var gap := 4 if compact else 8
 var pixels := side if side>0 else (14 if compact else (30 if b.size.y>=90 else 22))
 if b.get_meta("pictogram","")==key and b.get_meta("pictogram_side",0)==pixels: return
 b.set_meta("pictogram",key)
 b.set_meta("pictogram_side",pixels)
 b.set_meta("pictogram_inset",0 if above else pixels+gap)
 b.icon=ICONS.texture(key,pixels)
 b.expand_icon=false
 b.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER if above else HORIZONTAL_ALIGNMENT_LEFT
 b.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP if above else VERTICAL_ALIGNMENT_CENTER
 b.add_theme_constant_override("icon_max_width",pixels)
 b.add_theme_constant_override("h_separation",gap)

static func touch_text(b: Button, caption: String, default_size: int=15):
 if b.text==caption and b.get_meta("fit_width",0)==b.size.x-int(b.get_meta("pictogram_inset",0)): return
 b.text=caption
 var available := b.size.x-int(b.get_meta("pictogram_inset",0))
 b.set_meta("fit_width",available)
 var max_width := maxf(available-15.0,12.0)
 var font := b.get_theme_font("font")
 var candidate := default_size
 while candidate>11:
  var fits := true
  for line in caption.split("\n"):
   if font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,candidate).x>max_width:
    fits=false
    break
  if fits: break
  candidate-=1
 b.add_theme_font_size_override("font_size",candidate)

static var touch_knob: Texture2D

static func touch_slider(slider: HSlider):
 var rail := frame(Color("203d50"),Color("42616e"),5)
 rail.content_margin_top=5
 rail.content_margin_bottom=5
 slider.add_theme_stylebox_override("slider",rail)
 slider.add_theme_stylebox_override("grabber_area",frame(Color("4c95a3"),Color("4c95a3"),5))
 slider.add_theme_stylebox_override("grabber_area_highlight",frame(Color("72c6ce"),Color("72c6ce"),5))
 if touch_knob==null:
  var image := Image.create(24,24,false,Image.FORMAT_RGBA8)
  for y in range(24):
   for x in range(24):
    var radius := Vector2(x-11.5,y-11.5).length()
    if radius<11.8:
     image.set_pixel(x,y,Color(.73,.92,.94,clampf(11.8-radius,0,1)))
  touch_knob=ImageTexture.create_from_image(image)
 slider.add_theme_icon_override("grabber",touch_knob)
 slider.add_theme_icon_override("grabber_highlight",touch_knob)

# Measure with the engine's active font (including Korean fallback), then
# explicitly set the rectangle after the minimum-size change.
static func fit_rect_label(node: Label,area: Rect2,caption: String,preferred: int,wrap: bool=false):
 node.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
 node.text=caption
 node.size=area.size
 var font: Font=node.get_theme_font("font")
 var candidate: int=preferred
 while candidate>12:
  node.add_theme_font_size_override("font_size",candidate)
  node.size=area.size
  if node.get_minimum_size().y<=area.size.y and (wrap or font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,candidate).x<=area.size.x): break
  candidate-=1
 node.add_theme_font_size_override("font_size",candidate)
 node.position=area.position
 node.size=area.size
 node.clip_text=true
 node.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
