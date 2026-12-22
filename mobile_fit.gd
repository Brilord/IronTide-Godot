extends RefCounted
## Map Android's display-pixel safe rectangle back to design coordinates. The
## viewport transform includes letterboxing, scaling and screen origin.
const DESIGN := Vector2(1152,648)

static func fit_rect(safe: Rect2) -> Transform2D:
 var inner := Rect2(Vector2.ZERO,DESIGN).intersection(safe)
 if not inner.has_area(): return Transform2D.IDENTITY
 var scale_factor := minf(inner.size.x/DESIGN.x,inner.size.y/DESIGN.y)
 var corner := inner.position+(inner.size-DESIGN*scale_factor)*.5
 return Transform2D(Vector2(scale_factor,0),Vector2(0,scale_factor),corner)

static func display_fit(raw: Rect2i, screen_transform: Transform2D) -> Transform2D:
 if raw.size.x<=0 or raw.size.y<=0 or is_zero_approx(screen_transform.determinant()):
  return Transform2D.IDENTITY
 var inverse:=screen_transform.affine_inverse()
 var a:=inverse*Vector2(raw.position)
 var b:=inverse*Vector2(raw.end)
 return fit_rect(Rect2(a,b-a).abs())

static func apply_to(layer: CanvasLayer, window: Window):
 if not is_instance_valid(layer) or not OS.has_feature("mobile"): return
 var fit:=display_fit(DisplayServer.get_display_safe_area(),window.get_screen_transform())
 if not layer.transform.is_equal_approx(fit): layer.transform=fit
