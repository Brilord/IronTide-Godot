extends RefCounted

const DESIGN := Vector2(1152,648)

# Center the inset HUD without distorting its hit rectangles.
static func fit_rect(safe: Rect2) -> Transform2D:
 var bounds := Rect2(Vector2.ZERO,DESIGN)
 var inner := bounds.intersection(safe)
 if not inner.has_area() or inner.size.x<DESIGN.x*.67 or inner.size.y<DESIGN.y*.67:
  return Transform2D.IDENTITY
 var scale_factor := minf(inner.size.x/DESIGN.x,inner.size.y/DESIGN.y)
 var corner := inner.position+(inner.size-DESIGN*scale_factor)*.5
 return Transform2D(Vector2(scale_factor,0),Vector2(0,scale_factor),corner)

static func apply_to(layer: CanvasLayer, window: Window):
 if not OS.has_feature("mobile"): return
 var raw := DisplayServer.get_display_safe_area()
 if raw.size.x<=0 or raw.size.y<=0: return
 var back := window.get_screen_transform().affine_inverse()
 var top_left := back * Vector2(raw.position-window.position)
 var bottom_right := back * Vector2(raw.end-window.position)
 layer.transform=fit_rect(Rect2(top_left,bottom_right-top_left))
