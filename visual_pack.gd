extends RefCounted
## Original generated visual pack, with legacy-asset fallbacks.
## The rendering layer is deliberately independent of gameplay.
const ROOT := "res://assets/visual_pack/"
static var cache: Dictionary = {}

static func texture(name: String, suffix: String = "png") -> Texture2D:
 var path := ROOT + name + "." + suffix
 if cache.has(path): return cache[path]
 var tex := load(path) as Texture2D if ResourceLoader.exists(path) else null
 cache[path] = tex
 return tex

static func art_path(name: String, suffix: String) -> String:
 var file := ROOT + "fleet/" + name + ".png"
 if ResourceLoader.exists(file): return file
 return "res://assets/%s.%s" % [name,suffix]

static func region(stage: int) -> String:
 return ["tropical","arctic","industrial","tropical","arctic","tropical","industrial","industrial","arctic","industrial"][clampi(floori(float(stage-1)/10.0),0,9)]

static func horizon(name: String) -> float:
 # Measured from the generated panorama strips.
 return .70 if name=="industrial" else .74

static func seascape_rect(tex: Texture2D, name: String, pan: float, screen_width: float, sea_y: float) -> Rect2:
 var height: float=(sea_y-64.0)/horizon(name)
 var width: float=maxf(screen_width+70.0,height*float(tex.get_width())/float(tex.get_height()))
 var x: float=clampf(-(width-screen_width)*.22-pan*.35,screen_width-width,0.0)
 return Rect2(x,64.0,width,height)

static func harbor_level(progress: float) -> int:
 return clampi(floori(progress)+1,1,5)

static func draw_fx(canvas: CanvasItem, name: String, at: Vector2, extent: float, tint: Color = Color.WHITE, base: bool=false) -> bool:
 var tex := texture("fx/"+name)
 if tex==null: return false
 var dims := Vector2(extent,extent*float(tex.get_height())/float(tex.get_width()))
 canvas.draw_texture_rect(tex,Rect2(at-Vector2(dims.x*.5,dims.y if base else dims.y*.5),dims),false,tint)
 return true

static func draw_harbor(canvas: CanvasItem, level: int, enemy: bool, damaged: bool, x: float, y: float, width: float) -> bool:
 var name := "damaged" if damaged and level==5 else "level_%d"%level
 var tex := texture("harbors/"+name+("_enemy" if enemy else ""))
 if tex==null: return false
 var h := width*float(tex.get_height())/float(tex.get_width())
 var team_tint := Color(1.0,.83,.80) if enemy else Color.WHITE
 if damaged and level<5: team_tint=team_tint.lerp(Color(.63,.56,.52),.45)
 canvas.draw_texture_rect(tex,Rect2(x-width*.5,y-h,width,h),false,team_tint)
 if damaged and level<5: draw_fx(canvas,"smoke",Vector2(x,y-h*.64),width*.33,Color(1,1,1,.62),true)
 return true
