extends RefCounted
## Shared, cached steel finish and water-contact drawing for the original art.
## Surface geometry is presentation only; lane movement and combat are separate.

static var skins: Dictionary = {}

static func prepare(key: String, source: Texture2D, enemy: bool) -> Dictionary:
 if skins.has(key): return skins[key]
 var image: Image=source.get_image()
 if image.is_compressed(): image.decompress()
 image.convert(Image.FORMAT_RGBA8)
 var w: int=image.get_width()
 var h: int=image.get_height()
 var raw: PackedByteArray=image.get_data()
 var pixels: PackedByteArray=raw.duplicate()
 var generated: bool=source.resource_path.begins_with("res://assets/visual_pack/")
 var bottom: int=h-1
 for y in range(h-1,0,-1):
  var covered:=0
  for x in range(w/3,w*2/3):
   if raw[(y*w+x)*4+3]>140: covered+=1
  if covered>=w/10:
   bottom=y
   break
 var extents: Array[Vector2] = []
 for y in range(h):
  var start:=w
  var finish:=0
  var yf: float=float(y)/maxi(1,bottom)
  for x in range(w):
   var i: int=(y*w+x)*4
   var a: int=raw[i+3]
   if a==0: continue
   if a>130:
    start=mini(start,x)
    finish=maxi(finish,x)
   if generated:
    # Preserve generated paint and silhouette; add a cool steel rim and
    # subdued plating only to opaque pixels, never outside the original hull.
    var rim: float=.038 if y>=2 and raw[i-w*8+3]<96 and a>165 else 0.0
    var band: float=smoothstep(.65,.90,yf)
    var seam: float=-.018*band if (x+17*((y/11)%2))%41==0 or y%17==0 else 0.0
    pixels[i]=byte_channel(raw[i]/255.0+rim*.75+seam-.020*band)
    pixels[i+1]=byte_channel(raw[i+1]/255.0+rim+seam)
    pixels[i+2]=byte_channel(raw[i+2]/255.0+rim*1.25+seam+.013*band)
    continue
   var r: float=raw[i]/255.0
   var g: float=raw[i+1]/255.0
   var b: float=raw[i+2]/255.0
   var l: float=r*.12+g*.62+b*.26
   var panel: float=sin(x*.054+y*.071)*.026+sin(x*.11-y*.16)*.013
   var grain: float=float((x*79+y*67+x*y*13)%19-9)*.002
   var shade: float=.155+.82*l+panel+grain
   if y>=2 and raw[i-w*8+3]<96 and a>165: shade+=.066
   var band: float=smoothstep(.70,.85,yf)
   if band>.0:
    var seam: int=posmod(x+((y/11)%2)*17,37)
    if seam==0 or y%15==1: shade-=.055*band
    elif seam==1: shade+=.032*band
    shade-=.085*smoothstep(.83,1.0,yf)
   # Keep small original lights and painted trim, not the solid red color cast.
   var accent: float=.51*smoothstep(.30,.68,maxf(r,maxf(g,b))-minf(r,minf(g,b)))
   if enemy and r>g and g<.25: accent*=.28
   var accent_r: float=(r-l)*accent
   var accent_g: float=(g-l)*accent
   var accent_b: float=(b-l)*accent
   var warm: float=.027*band if enemy else 0.0
   pixels[i]=byte_channel(shade-.026+warm+accent_r)
   pixels[i+1]=byte_channel(shade+.035-warm+accent_g)
   pixels[i+2]=byte_channel(shade+.063-warm+accent_b)
  extents.append(Vector2(start,finish))
 var texture: ImageTexture=ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,pixels))
 var skin: Dictionary={"tex":texture,"size":Vector2(w,h),"bottom":float(bottom+1),"extents":extents}
 skins[key]=skin
 return skin

static func byte_channel(value: float) -> int:
 return clampi(roundi(value*255.0),0,255)

static func draft(width: float, shallow: bool) -> float:
 return clampf(width*(.024 if shallow else .044),2.7,10.0)

static func motion(x: float, time: float, rough: bool) -> float:
 return sin(time*1.8+x*.018)*(1.28 if rough else .48)+sin(time*2.4-x*.021)*(.34 if rough else .19)

static func anchor(skin: Dictionary, width: float, surface: float, heave: float, shallow: bool) -> float:
 var pad: float=(skin.size.y-skin.bottom)*width/skin.size.x
 return surface+draft(width,shallow)+pad+heave

static func cut_row(skin: Dictionary, width: float, anchor_y: float, surface: float) -> float:
 return clampf(skin.size.y+(surface+1.15-anchor_y)*skin.size.x/width,1.0,skin.size.y)

static func draw_surface(canvas: CanvasItem, skin: Dictionary, pos: Vector2, width: float, surface: float, facing: int, flip: bool, speed: float, time: float, reduced: bool, tint: Color=Color.WHITE):
 var tex: Texture2D=skin.tex
 var sz: Vector2=skin.size
 var scale: float=width/sz.x
 var top: float=pos.y-sz.y*scale
 var cut: float=cut_row(skin,width,pos.y,surface)
 var height: float=cut*scale
 var row: Vector2=skin.extents[mini(roundi(cut-1.0),int(sz.y)-1)]
 if row.y<=row.x: row=Vector2(sz.x*.18,sz.x*.82)
 if flip: row=Vector2(sz.x-row.y,sz.x-row.x)
 var left: float=pos.x-width*.5+row.x*scale
 var right: float=pos.x-width*.5+row.y*scale
 var stern: float=left if facing==1 else right
 # Dark water contact and short, horizontally stretched reflected bands.
 canvas.draw_line(Vector2(left-3.0,surface+2.3),Vector2(right+3.0,surface+2.3),Color(.04,.11,.16,.48),3.4,true)
 if not reduced:
  for band in range(4):
   var span: float=(right-left)*(.90-float(band)*.18)
   var offset: float=sin(time*2.9+float(band)*1.4+pos.x*.037)*(2.0+band*1.3)
   var center: float=(left+right)*.5+offset
   var yy: float=surface+4.2+band*2.5
   canvas.draw_line(Vector2(center-span*.5,yy),Vector2(center+span*.5,yy),Color(.20,.39,.46,.31-band*.058),2.1,true)
 var velocity: float=clampf(speed,0.0,1.3)
 var tail_length: float=width*(.09+.44*velocity)+6.0
 var origin:=Vector2(stern,surface+1.85)
 for i in range(2 if reduced else 3):
  var tail:=origin+Vector2(-facing*(tail_length+i*7.0),2.7+i*2.2+velocity*1.8)
  var middle:=origin.lerp(tail,.52)+Vector2(0,1.1+i*.7)
  var foam:=Color(.78,.94,.96,(.18+velocity*.17)*(1.0-i*.24))
  canvas.draw_polyline(PackedVector2Array([origin+Vector2(0,i*1.2),middle,tail]),foam,1.35,true)
 var area:=Rect2(pos.x-width*.5,top,width,height)
 var region:=Rect2(0,0,sz.x,cut)
 if flip: paint_reverse(canvas,tex,area,region,tint,sz.x)
 else: canvas.draw_texture_rect_region(tex,area,region,tint,false)
 # Broken bright edges tie the sprite to the plane of the waves without hiding the hull.
 for i in range(2 if reduced else 4):
  var portion: float=(i+.16)/4.0
  var run: float=maxf(3.2,(right-left)*(.10+.09*absf(sin(pos.x*.11+time*2.1+i))))
  var xx: float=lerpf(left,right,portion)
  canvas.draw_line(Vector2(xx,surface+1.25),Vector2(minf(xx+run,right),surface+1.60),Color(.80,.93,.95,.48 if i==0 else .31),1.45,true)
 var bow: float=right if facing==1 else left
 if velocity>.19:
  canvas.draw_polyline(PackedVector2Array([Vector2(bow-facing*8.0,surface+.75),Vector2(bow+facing*2.0,surface-.38),Vector2(bow+facing*(7.0+velocity*5.0),surface+2.1)]),Color(.79,.94,.99,.32+velocity*.18),1.35,true)

static func paint_reverse(canvas: CanvasItem, tex: Texture2D, area: Rect2, region: Rect2, tint: Color, full_width: float):
 # A flipped atlas, created once per skin, keeps the canvas camera transform intact.
 var key: String="flip:"+str(tex.get_instance_id())
 if not skins.has(key):
  var image: Image=tex.get_image()
  image.flip_x()
  skins[key]={"tex":ImageTexture.create_from_image(image)}
 var flipped: Texture2D=skins[key].tex
 var source:=Rect2(full_width-region.end.x,region.position.y,region.size.x,region.size.y)
 canvas.draw_texture_rect_region(flipped,area,source,tint,false)
