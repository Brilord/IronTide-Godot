extends RefCounted
## Non-interactive battle speech bubble: portrait, tail and one short message.
const UI=preload("res://ui_style.gd")
const ORIGIN:=Vector2(14,81)
const DURATION:=5.2
const INK:=Color("172c37")
const PAPER:=Color("f4efe3")

static func build(layer: CanvasLayer,portrait: Texture2D,officer: String) -> Dictionary:
 var card:=Panel.new()
 card.position=ORIGIN
 card.size=Vector2(484,86)
 card.mouse_filter=Control.MOUSE_FILTER_IGNORE
 card.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
 layer.add_child(card)
 var face_frame: Panel=UI.slab(card,Rect2(0,4,80,78),UI.INK,UI.TEAL,9)
 var face:=TextureRect.new()
 face.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 face.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
 face.mouse_filter=Control.MOUSE_FILTER_IGNORE
 face.texture=portrait
 face_frame.add_child(face)
 face.position=Vector2(4,4)
 face.size=Vector2(72,70)
 var tail:=Polygon2D.new()
 tail.polygon=PackedVector2Array([Vector2(84,39),Vector2(99,29),Vector2(99,51)])
 tail.color=PAPER
 card.add_child(tail)
 var bubble: Panel=UI.slab(card,Rect2(96,0,388,86),PAPER,Color("ccdfdd"),12)
 var name: Label=UI.label(bubble,officer,Rect2(14,5,360,20),14,Color("476270"))
 name.clip_text=true
 var line: Label=UI.label(bubble,"",Rect2(14,23,360,58),18,INK)
 line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 line.clip_text=true
 card.hide()
 return {"card":card,"text":line,"face":face}

static func animate(card: Panel,remaining: float):
 var enter: float=clampf((DURATION-remaining)/.16,0.0,1.0)
 card.position=ORIGIN+Vector2(-8.0*(1.0-enter),0.0)
 card.modulate.a=minf(enter,remaining*3.0)
 if remaining<=0.0: card.hide()
