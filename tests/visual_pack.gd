extends SceneTree
const PACK=preload("res://visual_pack.gd")
const GAME=preload("res://main.gd")

func _initialize():
 call_deferred("check_pack")

func check_pack():
 var total:=0
 for d in GAME.DATA:
  for side in ["","_enemy"]:
   var name: String=d.art+("" if d.art=="convoy" else side)
   var path:=PACK.art_path(name,"svg")
   assert(path.begins_with(PACK.ROOT),"Generated sprite missing: "+name)
   var tex:=load(path) as Texture2D
   assert(tex!=null and tex.get_width()>100 and tex.get_width()<=480)
   var im:=tex.get_image()
   assert(im.get_pixel(0,0).a<.1,"Sprite has opaque background: "+name)
   total+=1
 for level in range(1,6):
  for side in ["","_enemy"]:
   assert(PACK.texture("harbors/level_%d%s"%[level,side])!=null)
 for side in ["","_enemy"]:
  assert(PACK.texture("harbors/damaged"+side)!=null)
 for region in ["arctic","tropical","night","industrial"]:
  var tex:=PACK.texture("seas/"+region,"webp")
  assert(tex!=null)
  for pan in [0.0,455.0,1448.0]:
   var rect:=PACK.seascape_rect(tex,region,pan,1152.0,330.0)
   assert(rect.position.x<=0 and rect.end.x>=1152 and rect.end.y>=400)
   assert(is_equal_approx(rect.position.y+rect.size.y*PACK.horizon(region),330.0))
 for label in ["calm","storm","underwater"]: assert(PACK.texture("water/"+label,"webp")!=null)
 for label in ["blast_0","blast_1","blast_2","blast_3","splash_0","splash_1","splash_2","splash_3","smoke","muzzle","scorch","debris","fire_atlas"]: assert(PACK.texture("fx/"+label)!=null)
 var fingerprints: Dictionary={}
 for i in range(20):
  var path: String="res://assets/commander_%d.webp"%i
  var fallback: Texture2D=load(path) as Texture2D
  assert(fallback!=null and fallback.get_size()==Vector2(512,512),"512px officer "+str(i))
  var preferred: Texture2D=PACK.texture("crew/commander_%d"%i,"webp")
  if i in [0,2,3]:
   assert(preferred!=null and preferred.get_size()==Vector2(512,512),"replaced portrait override")
  var chosen: Texture2D=preferred if preferred!=null else fallback
  assert(chosen.get_width()==512 and chosen.get_height()==512)
  var fingerprint: String=FileAccess.get_sha256(path)
  assert(not fingerprints.has(fingerprint),"distinct officer portraits")
  fingerprints[fingerprint]=true
  assert(FileAccess.get_file_as_bytes(path).size()<=150000,"portrait size budget")

 for i in range(3): assert(PACK.texture("campaign/art_%d"%i,"webp")!=null)
 assert(PACK.texture("campaign/loading")!=null)
 for i in range(1,5): assert(PACK.texture("ui/medal_%d"%i)!=null)
 for name in ["ship","aircraft","submarine","harbor"]: assert(PACK.texture("ui/"+name)!=null)
 print("Visual pack checks passed: ", total, " fleet variants; all stage backdrops, base levels, water and effect textures, UI icons and portraits.")
 quit()
