extends SceneTree
const GAME=preload("res://main.gd")
const L10N=preload("res://localization.gd")
const HARBOR=preload("res://harbor_controls.gd")
const MOBILE=preload("res://mobile_fit.gd")
const CHECKPOINT=preload("res://battle_checkpoint.gd")
var checks:=0
var failures:=0

func _initialize():
 call_deferred("run")

func check(ok: bool,why: String):
 checks+=1
 if not ok:
  failures+=1
  push_error("Harbor controls check failed: "+why)

func click_at(at: Vector2):
 for down in [true,false]:
  var e:=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
  e.pressed=down
  e.position=at
  e.global_position=at
  root.push_input(e,true)
 await process_frame

func tap(button: Button):
 await click_at(button.get_global_transform_with_canvas()* (button.size*.5))

func press(b,key: Key):
 var e:=InputEventKey.new()
 e.pressed=true
 e.keycode=key
 b._unhandled_input(e)

func selected(b,defenses: bool) -> bool:
 return b.dock_harbor and b.harbor_defenses==defenses and b.harbor_upgrades_tab.button_pressed==not defenses and b.harbor_defenses_tab.button_pressed==defenses and b.aim_toggle.visible==defenses and b.upgrade_buttons[b.upgrade_page*6+5].visible==not defenses and b.turret_button.visible==defenses

func design_rect(b,c: Button) -> Rect2:
 return Rect2(c.position+(b.upgrade_window.position if c.get_meta("upgrade_card",false) else Vector2.ZERO),c.size)

func visible_layout(b):
 var buttons: Array[Button]=[b.fleet_tab,b.harbor_tab,b.harbor_upgrades_tab,b.harbor_defenses_tab]
 if b.harbor_defenses:
  buttons.append_array(b.defense_buttons)
  buttons.append(b.turret_button)
  buttons.append(b.aim_toggle)
 else:
  for card in b.upgrade_buttons:
   if card.visible: buttons.append(card)
  if b.upgrade_prev.visible:
   buttons.append(b.upgrade_prev)
   buttons.append(b.upgrade_next)
 for i in range(buttons.size()):
  var c: Button=buttons[i]
  var bounds:=design_rect(b,c)
  var fixed: bool=c.has_node("CardCaption")
  var caption: Control=HARBOR.card_caption(c) if fixed else c
  check(c.visible and bounds.size.x>=60 and bounds.size.y>=45 and Rect2(0,0,1152,648).encloses(bounds),"inside layout "+caption.text+" "+str(bounds))
  var pager: bool=c==b.upgrade_prev or c==b.upgrade_next
  if not pager:
   check((c.get_node("CardIcon").texture!=null if fixed else c.icon!=null),"icon remains visible "+caption.text)
   check(not c.disabled,"tappable "+caption.text)
  for j in range(i):
   check(not bounds.intersects(design_rect(b,buttons[j])),"no overlap "+str(bounds)+" "+str(design_rect(b,buttons[j])))
  var font: Font=caption.get_theme_font("font")
  var fs: int=caption.get_theme_font_size("font_size")
  for line in caption.text.split("\n"):
   check(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<=caption.size.x-(0 if fixed else int(c.get_meta("pictogram_inset",0))+12),"caption fits: "+line)
  if fixed:
   check(c.get_minimum_size().y<=c.size.y and c.size==c.custom_minimum_size,"fixed control size "+caption.text)
   check(Rect2(Vector2.ZERO,c.size).encloses(Rect2(caption.position,caption.size)) and caption.get_minimum_size().y<=caption.size.y,"entire rendered caption fits: "+caption.text+" size "+str(caption.size)+" minimum "+str(caption.get_minimum_size())+" fontsize "+str(fs))
   if c.get_meta("upgrade_card",false):
    var lines:=HARBOR.upgrade_labels(c)
    for row in range(lines.size()):
     var line: Label=lines[row]
     check(Rect2(Vector2.ZERO,c.size).encloses(line.get_rect()) and line.get_minimum_size().y<=line.size.y,"upgrade line inside")
     check(line.get_theme_font("font").get_string_size(line.text,HORIZONTAL_ALIGNMENT_LEFT,-1,line.get_theme_font_size("font_size")).x<=line.size.x,"upgrade line font width")
     for earlier in range(row):
      check(not line.get_rect().intersects(lines[earlier].get_rect()),"upgrade lines separate")
   var glyph: TextureRect=c.get_node("CardIcon")
   check(Rect2(Vector2.ZERO,c.size).encloses(Rect2(glyph.position,glyph.size)) and not Rect2(glyph.position,glyph.size).intersects(Rect2(caption.position,caption.size)),"icon inside card and separate from text")

func test_locale(b,language: String):
 L10N.set_language(language)
 b.restart(false)
 b.set_process(false)
 b.cash=85.0
 b.stage=3
 b.hacked_mode=false
 b.set_dock(true)
 b.set_harbor_page(false)
 b.update_hud()
 check(HARBOR.upgrade_rendered_text(b.upgrade_buttons[0])==HARBOR.upgrade_caption(b,0,HARBOR.upgrade_state(b,0)) and HARBOR.upgrade_rendered_text(b.upgrade_buttons[0]).contains(L10N.t("SHORT %d")%45),"localized short supply card "+language)
 check(b.upgrade_buttons[0].modulate!=Color.WHITE,"short card dimmed")
 visible_layout(b)
 b.set_harbor_page(true)
 check(HARBOR.card_caption(b.defense_buttons[1]).text.contains(L10N.t("STAGE %d")%4),"stage lock label "+language)
 check(HARBOR.card_caption(b.defense_buttons[0]).text.contains(L10N.t("SHORT %d")%45),"defense short label")
 check(HARBOR.card_caption(b.turret_button).text.contains(L10N.t("Harbor battery")) and HARBOR.card_caption(b.turret_button).text.contains("0/1") and HARBOR.card_caption(b.turret_button).text.contains(L10N.t("SHORT %d")%135),"battery role, cap and price")
 check(b.turret_button.tooltip_text==L10N.t("Fires at surface ships near the harbor."),"battery tooltip")
 visible_layout(b)
 b.cash=1000.0
 b.lv[5]=1
 b.turrets=2
 b.defense_counts[0]=2
 b.update_hud()
 check(HARBOR.card_caption(b.turret_button).text.contains(L10N.t("MAX (Base Lv %d)")%1),"max battery explains Base level")
 check(HARBOR.card_caption(b.defense_buttons[0]).text.contains(L10N.t("MAX")) and HARBOR.card_caption(b.defense_buttons[0]).text.contains("2/2"),"max defense count")
 b.set_harbor_page(false)
 b.lv[2]=3
 b.lv[4]=15
 b.update_hud()
 check(HARBOR.upgrade_rendered_text(b.upgrade_buttons[2]).contains(L10N.t("Lv %d/%d")%[3,15]) and HARBOR.upgrade_rendered_text(b.upgrade_buttons[2]).contains(L10N.t("%d coins")%b.up_cost(2)),"current and next cost")
 check(HARBOR.upgrade_rendered_text(b.upgrade_buttons[4]).contains(L10N.t("MAX")) and HARBOR.upgrade_rendered_text(b.upgrade_buttons[4]).contains(L10N.t("Lv %d/%d")%[15,15]),"max level")
 check(b.upgrade_buttons[4].get_node("MaxBadge").visible and b.upgrade_buttons[4].get_node("LevelProgress").value==15,"gold max badge and progress")
 b.change_upgrade_page(1)
 check(b.upgrade_page_label.text=="2/2" and b.upgrade_buttons[6].visible and not b.upgrade_buttons[0].visible,"page 2")
 visible_layout(b)
 b.change_upgrade_page(-1)
 b.paused=true
 b.update_hud()
 check(HARBOR.upgrade_rendered_text(b.upgrade_buttons[0]).contains(L10N.t("PAUSED")) and not b.upgrade_buttons[0].disabled,"paused card remains tappable")
 b.paused=false

func run():
 # Open with explicit locale; actual translated controls get instantiated.
 for language in ["en","ko"]:
  L10N.set_language(language)
  var b=load("res://Main.tscn").instantiate()
  b.configured=true
  b.muted=true
  b.stage=3
  root.add_child(b)
  b.set_process(false)
  test_locale(b,language)
  check(HARBOR.card_caption(b.harbor_upgrades_tab).text==L10N.t("Base upgrades") and HARBOR.card_caption(b.harbor_defenses_tab).text==L10N.t("Defenses & turret"),"both tab names "+language)
  check(selected(b,false),"Base selected")
  await tap(b.harbor_upgrades_tab)
  check(selected(b,false),"active Base tab stays selected")
  await tap(b.harbor_defenses_tab)
  check(selected(b,true),"one tap reaches Defenses")
  await tap(b.harbor_defenses_tab)
  check(selected(b,true),"active Defenses stays selected")
  await tap(b.harbor_upgrades_tab)
  check(selected(b,false),"one tap returns to Base")
  b.cash=85.0
  b.update_hud()
  var haptics: int=b.feedback.haptic_requests
  var original_level: int=b.lv[0]
  await tap(b.upgrade_buttons[0])
  check(b.cash==85.0 and b.lv[0]==original_level and b.harbor_notice==L10N.t("Need %d more coins")%45,"unaffordable upgrade rejected with reason")
  check(b.message.text==b.harbor_notice and b.harbor_notice_time==2.4 and b.harbor_pulse_card==b.upgrade_buttons[0],"notice and short pulse shown")
  check(b.feedback.haptic_requests==haptics+1,"existing haptics requested")
  b.set_harbor_page(true)
  await tap(b.defense_buttons[1])
  check(b.cash==85 and b.defense_counts[1]==0 and b.harbor_notice==L10N.t("Unlocks at Stage %d")%4,"locked defense no spend")
  await tap(b.defense_buttons[0])
  check(b.harbor_notice==L10N.t("Already at maximum") and b.defense_counts[0]==2,"max card explains cap")
  b.turrets=0
  b.lv[5]=0
  b.paused=true
  b.update_hud()
  await tap(b.turret_button)
  check(b.harbor_notice==L10N.t("Resume the battle to build") and b.message.text==b.harbor_notice and b.cash==85 and b.turrets==0,"paused feedback visible")
  b.tick_harbor_feedback(2.5)
  b.update_hud()
  check(b.harbor_notice_time==0 and not b.harbor_pulse_overlay.visible and b.message.text==L10N.t("PAUSED"),"feedback expires during pause")
  b.paused=false
  b.units.clear()
  b.set_dock(false)
  check(not b.harbor_upgrades_tab.visible and not b.harbor_defenses_tab.visible and not b.aim_toggle.visible,"sub-tabs hidden in Fleet")
  # Routed taps through viewport, with non-identity safe-area transform.
  b.ui_layer.transform=MOBILE.fit_rect(Rect2(8,6,1135,630))
  await click_at(Vector2(125,b.SEA-55))
  check(selected(b,true) and b.harbor_pulse_card==b.turret_button and b.harbor_pulse_time==2.0,"world gun tap opens Defenses and highlights battery")
  b.set_dock(false)
  await click_at(Vector2(48,b.SEA-55))
  check(selected(b,false) and b.harbor_pulse_card==b.upgrade_buttons[5],"world building tap opens Base and highlights Base card")
  b.set_dock(false)
  b.spawn(0,1)
  b.units[-1].x=125
  b.units[-1].visual_y=b.SEA
  var ship: Dictionary=b.units[-1]
  await click_at(b.INSPECT.bounds(b,ship).get_center())
  check(not b.dock_harbor and b.inspect_uid==ship.uid and b.inspect_panel.visible,"friendly hull wins over harbor hit region")
  await tap(b.harbor_tab)
  check(b.inspect_uid==-1 and not b.inspect_panel.visible,"opening Harbor clears inspector")
  b.ui_layer.transform=Transform2D.IDENTITY
  b.set_harbor_page(true)
  b.cash=1000.0
  b.defense_counts[0]=0
  b.update_hud()
  await tap(b.defense_buttons[0])
  check(b.defense_counts[0]==1 and b.cash==870.0 and b.inspect_uid==-1 and b.dock_harbor,"paid tap buys exactly once; no underlying inspection")
  press(b,KEY_6)
  check(b.turrets==1 and b.cash==650.0,"digit 6 buys battery on Defenses")
  press(b,KEY_TAB)
  check(selected(b,false),"Tab switches to visible Base tab")
  press(b,KEY_6)
  check(b.lv[5]==1 and b.cash==400.0 and b.turrets==1,"digit 6 upgrades Base on Base")
  press(b,KEY_TAB)
  check(selected(b,true),"Tab switches to visible Defenses tab")
  # Checkpoint retains selected dock/page (without persisting ephemeral pulse).
  var snapshot:=CHECKPOINT.capture(b)
  b.set_dock(false)
  check(CHECKPOINT.restore(b,snapshot,false) and selected(b,true),"checkpoint restores correct sub-tab")
  b.aim_toggle.pressed.emit()
  check(b.aim_drawer.visible,"aim panel open")
  press(b,KEY_ESCAPE)
  check(not b.aim_drawer.visible and selected(b,true),"Back first closes aim panel")
  b.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST) # configured battle delegates OS notification
  b.handle_back()
  check(selected(b,false) and not b.paused,"Back from Defenses to Base")
  press(b,KEY_ESCAPE)
  check(not b.dock_harbor and not b.paused,"Back from Base to Fleet")
  press(b,KEY_ESCAPE)
  check(b.paused and b.more_cover.visible,"Back from Fleet opens pause menu")
  b.queue_free()
  await process_frame
 # Tutorial is still a one-card Harbor, including keyboard operation.
 L10N.set_language("ko")
 var learn=load("res://Main.tscn").instantiate()
 learn.configured=true
 learn.training=true
 learn.muted=true
 root.add_child(learn)
 learn.set_process(false)
 learn.deploy(0)
 learn.set_dock(true)
 check(learn.training_step==1 and learn.upgrade_buttons[0].visible and not learn.upgrade_buttons[1].visible and not learn.harbor_defenses_tab.visible,"training only displays Income")
 press(learn,KEY_1)
 check(learn.training_step==2 and learn.lv[0]==1,"training Income advances lesson")
 learn.queue_free()
 await process_frame
 print("Harbor controls checks: %d assertions, %d failures."%[checks,failures])
 quit(1 if failures else 0)
