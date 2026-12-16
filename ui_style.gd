extends RefCounted
# Shared bridge and combat display palette.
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

static func label(parent: Node,text: String,area: Rect2,font_size: int,tint: Color=WHITE) -> Label:
 var node=Label.new()
 node.text=text
 node.position=area.position
 node.size=area.size
 node.mouse_filter=Control.MOUSE_FILTER_IGNORE
 node.add_theme_font_size_override("font_size",font_size)
 node.add_theme_color_override("font_color",tint)
 parent.add_child(node)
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
