extends RefCounted
## Original vector pictograms; cached at each of three UI sizes.
const SHIP = 'M2 15h20l-3 5H7zM7 15V9h9v6m-6-6V5h3v4'
const WAVE = 'M2 18q2-3 5 0t5 0t5 0t5 0'
const MARK = 'M17 3v5m-2.5-2.5h5'
const SHELL = 'M4 11l8-5h4l-2 4-8 5z'
const BOMB = 'M10 3l5 1-1 4c5 5 0 9-3 7-3-1-3-4-1-6l-2-2z'
const GLYPHS = {
 "play": 'M8 4l12 8-12 8z',
 "fleet": SHIP,
 "more": 'M5 12h.1m6.9 0h.1m6.9 0h.1',
 "back": 'M10 5l-7 7 7 7M4 12h16',
 "next": 'M14 5l7 7-7 7m6-7H4',
 "learn": 'M3 10l9-5 9 5-9 5zM6 12v5c3 3 9 3 12 0v-5m3-2v6',
 "campaign": 'M4 21V3m1 1h15l-3 5 3 5H5',
 "survival": 'M3 12c2-8 7-6 9 0s7 8 9 0-3-6-5-4m-8 8c-2 2-6 1-5-4',
 "practice": 'M7 13l3-4m-4 2h5m5 1h.1m3-2h.1M6 6h12c4 0 6 11 2 12l-4-3H8l-4 3C0 17 2 6 6 6z',
 "harbor": 'M12 7v13M8 10h8M3 15c2 8 16 8 18 0m-18 0v4m18-4v4M14 5a2 2 0 1 1-4 0 2 2 0 0 1 4 0z',
 "shipyard": 'M2 17h20m-17 0 3 4h9l3-4M4 14V4h16m-4 0v7l-2 2',
 "officer": 'M16 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0zM4 21v-2c0-6 16-6 16 0v2',
 "research": 'M9 3h6m-5 0v7l-5 8q-1 3 2 3h10q3 0 2-3l-5-8V3m-6 13h8',
 "dorm": 'M3 19V5m0 11h18v3m0-3v-4H3m3 0V8h5v4',
 "settings": 'M4 6h16M4 12h16M4 18h16M9 4v4m6 2v4m-7 2v4',
 "save": 'M5 3h11l4 4v14H4V3zm3 0v6h8V3m-8 18v-7h8v7',
 "book": 'M12 6c-3-2-6-3-10-2v15c4-1 7 0 10 2 3-2 6-3 10-2V4c-4-1-7 0-10 2v15',
 "orders": 'M8 5h-3v16h14V5h-3m-8-2h8v5H8zm0 9h8m-8 4h6',
 "exit": 'M12 4H4v16h8m-3-8h12m-4-4 4 4-4 4',
 "audio": 'M3 10h4l5-5v14l-5-5H3zm13-2q5 4 0 8m3-11q7 7 0 14',
 "mute": 'M3 10h4l5-5v14l-5-5H3zm13 0 5 5m0-5-5 5',
 "battery": 'M3 7h16v10H3zm16 3h3v4h-3M6 10h8v4H6z',
 "radio": 'M5 10a7 7 0 0 1 14 0v4m-14-4v5h3v-4H5m14 0h-3v5h3m0 0q0 4-7 4',
 "copy": 'M8 8h12v13H8zm8-3V3H4v13h2',
 "paste": 'M8 6H5v15h14V6h-3M8 3h8v6H8zm1 13h6m-6-3h6',
 "import": 'M12 3v12m-4-4 4 4 4-4M4 15v5h16v-5',
 "check": 'M4 12l5 5L20 6',
 "refit": 'M15 4a5 5 0 0 0-6 6L3 16a2 2 0 0 0 3 3l6-6a5 5 0 0 0 7-6l-4 4-3-3z',
 "gift": 'M4 10h16v11H4zm-1-4h18v4H3zm9 0v15m0-15C6 7 6 1 9 2q2 0 3 4c6 1 6-5 3-4q-2 0-3 4',
 "train": 'M3 10v4m3-7v10m12-10v10m3-7v4M6 12h12',
 "shield": 'M12 3l8 4v5q0 6-8 9-8-3-8-9V7zm-3 9 2 2 4-4',
 "target": 'M20 12a8 8 0 1 1-16 0 8 8 0 0 1 16 0zM12 2v5m0 10v5M2 12h5m10 0h5',
 "air": 'M3 12l18-6-5 8 2 4-4-1-3 3 1-6z',
 "moon": 'M20 15A8 8 0 1 1 10 4a7 7 0 0 0 10 11z',
 "trophy": 'M8 4h8v7q-4 7-8 0zm0 2H4q0 6 5 6m7-6h4q0 6-5 6m-3 3v5m-4 0h8',
 "skill": 'M12 2l2.5 7.5L22 12l-7.5 2.5L12 22l-2.5-7.5L2 12l7.5-2.5z',
 "pause": 'M8 5v14m8-14v14',
 "advance": 'M8 5l6 7-6 7m6-14 6 7-6 7',
 "hold": 'M6 6h12v12H6z',
 "retreat": 'M16 5l-6 7 6 7m-6-14-6 7 6 7',
 "speed": 'M3 5l8 7-8 7zm10 0 8 7-8 7z',
 "restart": 'M5 9a8 8 0 1 1 0 7m0-12v5h5',
 "close": 'M5 5l14 14M5 19 19 5',
 "up": 'M6 13l6-6 6 6m-6-6v13',
 "down": 'M6 11l6 6 6-6m-6 6V4',
 "coins": 'M20 7c0 5-16 5-16 0s16-5 16 0zM4 7v10c0 5 16 5 16 0V7m-16 5c0 5 16 5 16 0',
 "cannon_hit": SHELL+'M3 20h18l-3 2H6z'+MARK,
 "cannon_miss": SHELL+WAVE+'M17 10l2 4m2-3-1 3',
 "machine": 'M2 6h8m3 0h7M3 12h6m3 0h9M2 18h9m4 0h6',
 "flak": 'M12 3v5m0 8v5m-9-9h5m8 0h5M5 5l4 4m6 6 4 4M5 19l4-4m6-6 4-4',
 "rocket": 'M9 13l7-8 5-2-1 5-7 8zm0 0-4 1-2 4 5-1m5-1-1 4-4 2 1-4',
 "bomb_hit": BOMB+'M3 19h18l-3 3H6z'+MARK,
 "bomb_miss": BOMB+WAVE,
 "torpedo": 'M6 12l3-3h8l4 3-4 3H9zM2 10h2m-3 4h3'+WAVE,
 "air_torpedo": 'M3 7l11-4-3 5-2 3-1-3zm11 3 5 4M3 18q2-3 5 0t5 0t5 0t5 0',
 "depth": 'M2 7q2-3 5 0t5 0t5 0t5 0M10 11h4v7h-4zM7 19l-3 2m13-2 3 2',
 "tracer": 'M2 17 11 9m-4 11 7-6m1-8 2-2m1 7 3-3m-4 9 4-4'
}
const VISUAL=preload("res://visual_pack.gd")
const PACK_ICONS={"fleet":"ship","air":"aircraft","harbor":"harbor","torpedo":"submarine"}
static var cache: Dictionary = {}

static func texture(key: String, side: int) -> Texture2D:
 var id := "%s:%d"%[key,side]
 if cache.has(id): return cache[id]
 if PACK_ICONS.has(key) and side>=22:
  var art: Texture2D=VISUAL.texture("ui/"+PACK_ICONS[key])
  if art!=null:
   var icon_image: Image=art.get_image()
   icon_image.resize(side,side,Image.INTERPOLATE_LANCZOS)
   cache[id]=ImageTexture.create_from_image(icon_image)
   return cache[id]
 var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 24 24"><path fill="none" stroke="#9fe3eb" stroke-width="1.85" stroke-linecap="round" stroke-linejoin="round" d="%s"/></svg>'%[side,side,GLYPHS[key]]
 var source := Image.new()
 if source.load_svg_from_string(svg)!=OK: return null
 var result := ImageTexture.create_from_image(source)
 cache[id]=result
 return result
