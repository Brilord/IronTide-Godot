extends SceneTree
const L10N=preload("res://localization.gd")
const CAT=preload("res://fleet_catalog.gd")
const EXP=preload("res://expansion.gd")
const RADIO=preload("res://officer_radio.gd")
const OBJ=preload("res://objectives.gd")
const CLASSIC=preload("res://classic_roster.gd")
const OPENINGS=preload("res://classic_openings.gd")
const ENCOUNTERS=preload("res://encounters.gd")
const RANGE=preload("res://projectile_range.gd")
const PREVIEW=preload("res://fleet_preview.gd")
var failures=0

func _initialize():
 call_deferred("run")

func check(ok: bool,why: String):
 if not ok:
  failures+=1
  push_error("Localization check failed: "+why)

func button_with(parent: Node,txt: String) -> Button:
 for child in parent.get_children():
  if child is Button and child.text==txt: return child
  var nested=button_with(child,txt)
  if nested!=null: return nested
 return null

func key(value: String):
 check(L10N.CATALOG.KO.has(value),"Missing key: "+value)

func run():
 check(L10N.default_language("ko_KR")=="ko" and L10N.default_language("en_US")=="en" and L10N.default_language("ja_JP")=="en","Device locale selection")
 var formats=RegEx.new()
 formats.compile("%(?:%|0?[0-9]*(?:\\.[0-9]+)?[dsf])")
 for k in L10N.CATALOG.KO:
  var ko: String=L10N.CATALOG.KO[k]
  check(not k.strip_edges().is_empty() and not ko.strip_edges().is_empty(),"Nonempty strings: "+k)
  check(not ko.contains("TODO") and not ko.contains("PLACEHOLDER"),"No placeholders: "+k)
  L10N.set_language("en")
  check(L10N.t(k)==k,"English key available: "+k)
  L10N.set_language("ko")
  check(L10N.t(k)==ko and ko!=k,"Korean key available: "+k)
  var en_args: Array[String]=[]
  var ko_args: Array[String]=[]
  for item in formats.search_all(k): en_args.append(item.get_string())
  for item in formats.search_all(ko): ko_args.append(item.get_string())
  check(en_args==ko_args,"Preserve printf formats: "+k)
 for d in CAT.DATA: key(d.name)
 for d in CAT.DEFENSES: key(d.name)
 for group in [CAT.ROLE,EXP.CHAPTERS,EXP.OPERATIONS,EXP.OFFICERS,EXP.RESEARCH,EXP.SHIP_CLASSES,OBJ.NAMES,PREVIEW.MODE_NAMES,PREVIEW.MODE_NOTES]:
  for v in group: key(v)
 for d in CLASSIC.BOSSES:
  key(d.name)
  key(d.flavor)
 for d in OPENINGS.STAGES: key(d.note)
 for v in ENCOUNTERS.NAMES.values(): key(v)
 for v in ENCOUNTERS.TIPS.values(): key(v)
 for c in RANGE.CARDS:
  for i in [0,1,3]: key(c[i])
 for group in [RADIO.CHAT,RADIO.LINES]:
  for values in group.values():
   for v in values: key(v)
 var font: Font=L10N.font()
 for code in range(0xAC00,0xD7A4): check(font.has_char(code),"Hangul syllable U+%04X"%code)
 for code in [0x1100,0x1161,0x3131,0x314F,0x2605,0x2606,0x25B6]:
  check(font.has_char(code),"Additional font glyph U+%04X"%code)
 # An existing save must cache the selected language, not the device locale.
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 await process_frame
 menu.set_language("en")
 check(button_with(menu.root,"ENGLISH")!=null and button_with(menu.root,"BACK")!=null,"English settings rendered")
 var korean=button_with(menu.root,"한국어")
 check(korean!=null,"Korean toggle available")
 if korean!=null: korean.pressed.emit()
 check(L10N.language=="ko" and button_with(menu.root,"뒤로")!=null,"Toggle immediately rebuilds settings")
 var cfg=ConfigFile.new()
 check(cfg.load(menu.SAVE)==OK and cfg.get_value("settings","language")=="ko","Korean selection saved")
 menu.show_main()
 check(button_with(menu.root,"시작")!=null,"Korean command deck")
 menu.show_play()
 check(button_with(menu.root,"기초 훈련")!=null,"Korean play screen")
 menu.show_difficulty()
 check(button_with(menu.root,"쉬움\n여유롭게 배우기\n작전 01 해금")!=null,"Korean difficulty unlock status")
 menu.launch_training()
 await process_frame
 check(menu.battle.training_title.text.contains("경비정"),"Korean training HUD")
 var b=menu.battle
 check(b.pause_button.get_theme_font("font").has_char(0xD55C),"Default theme renders Hangul")
 b.queue_free()
 menu.queue_free()
 await process_frame
 var reload=load("res://Campaign.tscn").instantiate()
 root.add_child(reload)
 await process_frame
 check(L10N.language=="ko" and button_with(reload.root,"시작")!=null,"Korean restored after reload")
 reload.set_language("en")
 reload.show_main()
 check(button_with(reload.root,"PLAY")!=null,"English restored immediately")
 check(cfg.load(reload.SAVE)==OK and cfg.get_value("settings","language")=="en","English selection saved")
 print("Localization: %d bilingual keys, 11172 Hangul syllables, switching and persistence; %d failures"%[L10N.CATALOG.KO.size(),failures])
 reload.queue_free()
 await process_frame
 quit(1 if failures else 0)
