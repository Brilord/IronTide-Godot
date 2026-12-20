extends SceneTree
const FIRE=preload("res://battle_fire.gd")
const RULES=preload("res://beginner_ui.gd")
const RADIO=preload("res://officer_radio.gd")
const BUBBLE=preload("res://officer_bubble.gd")
const PACK=preload("res://visual_pack.gd")

func _initialize():
 call_deferred("run")

func run():
 var tex: Texture2D=PACK.texture("fx/fire_atlas")
 assert(tex!=null and tex.get_size()==Vector2(512,512))
 var im: Image=tex.get_image()
 for frame in range(4):
  var area: Rect2=FIRE.frame_rect(tex,frame)
  assert(area.size==Vector2(256,256))
  assert(Rect2(Vector2.ZERO,tex.get_size()).encloses(area))
  assert(im.get_pixelv(Vector2i(area.position+Vector2(3,3))).a<.1)
  var pixels:=0
  for y in range(int(area.position.y),int(area.end.y),4):
   for x in range(int(area.position.x),int(area.end.x),4):
    if im.get_pixel(x,y).a>.5: pixels+=1
  assert(pixels>100,"each generated cell contains a visible flame")
 assert(FIRE.frame_index(0.0,0,false)!=FIRE.frame_index(.14,0,false))
 assert(FIRE.frame_index(0.0,0,true)==FIRE.frame_index(.14,0,true))
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.muted=true
 b.stage=12
 root.add_child(b)
 b.set_process(false)
 b.enemy_timer=10000.0
 b.weather=0
 b.auto_return=false
 assert(b.simple_controls and not b.order_toggle.visible and b.menu_orders.visible)
 assert(b.recommended_kind==0 and b.dock_caption.text.contains("gold ship"))
 var old_cash: float=b.cash
 b.update_hud()
 assert(b.orders.is_empty() and b.cash==old_cash,"suggesting a card does not buy it")
 b.spawn(9,-1)
 b.units[-1].x=480.0
 b.update_hud()
 assert(b.recommended_kind in [1,3,9,13,b.AA_BOAT],"air threat suggests a legal air-defense unit")
 b.units.clear()
 b.spawn(6,-1)
 b.units[-1].x=480.0
 b.units[-1].depth=.8
 b.units[-1].detected=true
 b.update_hud()
 assert(b.recommended_kind in [1,2,8,10],"detected sub suggests a sonar unit")
 b.cash=0
 b.update_hud()
 assert(b.recommended_kind==-1,"cannot highlight an unaffordable unit")
 assert(b.radio_card.visible and b.radio_card.mouse_filter==Control.MOUSE_FILTER_IGNORE)
 b.radio("air",true)
 assert(b.radio_text.text==RADIO.chat("air",b.commander))
 var line: String=b.radio_text.text
 b.radio("sonar")
 assert(b.radio_text.text==line,"cooldown stops distracting chatter")
 b.radio("danger",true)
 assert(b.radio_text.text==RADIO.chat("danger",b.commander),"urgent warnings override")
 b.paused=true
 var time: float=b.radio_time
 b.tick_radio(10)
 assert(b.radio_time==time)
 b.paused=false
 b.tick_radio(BUBBLE.DURATION+.1)
 assert(not b.radio_card.visible)
 b.toggle_radio()
 b.radio("air",true)
 assert(not b.radio_card.visible,"player can disable chat bubbles")
 b.toggle_radio()
 assert(b.radio_card.visible)
 b.toggle_controls()
 assert(not b.simple_controls and b.order_toggle.visible and b.recommended_kind==-1)
 b.toggle_controls()
 assert(b.simple_controls and not b.order_toggle.visible)
 # Visual damage, no new health or combat changes.
 b.units.clear()
 b.spawn(4,1)
 var ship: Dictionary=b.units.back()
 ship.x=380.0
 ship.visual_y=b.SEA
 assert(FIRE.gather(b).is_empty())
 ship.hp*=.2
 var flames:=FIRE.gather(b)
 assert(flames.size()>=1 and flames[0].at.y<b.SEA)
 var first: Vector2=flames[0].at
 var hp: float=ship.hp
 ship.x+=25.0
 assert(absf(FIRE.gather(b)[0].at.x-first.x-25.0)<.01 and ship.hp==hp)
 b.units.clear()
 for i in range(35):
  b.spawn(4,1)
  b.units[-1].x=240.0+i*14.0
  b.units[-1].hp*=.1
  b.units[-1].visual_y=b.SEA
 b.spawn(6,-1)
 b.units[-1].x=400
 b.units[-1].hp*=.1
 b.home_hp=b.max_home()*.15
 assert(FIRE.gather(b).size()==FIRE.LIMIT and FIRE.gather(b)[0].priority>2.0)
 b.low_power=true
 assert(FIRE.gather(b).size()==FIRE.SAVER_LIMIT)
 b.camera_x=b.FIELD-b.W
 assert(FIRE.gather(b).is_empty(),"off-camera fires never fill the draw budget")
 b.restart(false)
 assert(FIRE.gather(b).is_empty(),"replay resets fire source state")
 b.queue_free()
 await process_frame
 print("Fire and Simple UI checks passed: 4 transparent atlas cells, ship/harbor anchoring, caps, pause, officer bubbles, guidance, detailed mode and replay.")
 quit()
