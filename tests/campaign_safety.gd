extends SceneTree
const L10N=preload("res://localization.gd")
const CHECKPOINT=preload("res://battle_checkpoint.gd")
const AUDIO=preload("res://battle_audio.gd")
var checks=0
var failures=0

func _initialize():
 call_deferred("run")

func check(ok: bool, why: String):
 checks+=1
 if not ok:
  failures+=1
  push_error("Campaign safety: "+why)

func find_stage(menu, st: int) -> Button:
 for child in menu.root.get_children():
  if child is Button and child.get_meta("stage",0)==st: return child
 return null

func labels_fit(card: Control):
 for l in card.get_children():
  if l is Label:
   check(Rect2(Vector2.ZERO,card.size).grow(.5).encloses(Rect2(l.position,l.size)), "caption rectangle inside card")
   check(l.get_minimum_size().y<=l.size.y+1,"actual font height "+l.text)
   if l.autowrap_mode==TextServer.AUTOWRAP_OFF:
    check(l.get_theme_font("font").get_string_size(l.text,HORIZONTAL_ALIGNMENT_LEFT,-1,l.get_theme_font_size("font_size")).x<=l.size.x+1,"actual font width "+l.text)

func run():
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.set_process(false)
 menu.muted=true
 menu.opened.assign([8,12,5])
 menu.difficulty=0
 menu.commander=1
 menu.ratings={"0:1":3,"0:2":2,"0:3":1}
 menu.record_stages={"0:1":{"best_stars":3,"best_time_ms":72500,"best_score":36382,"clears":2}}
 menu.record_totals.battles=6
 menu.credits=1723
 menu.write_save()
 for language in ["ko","en"]:
  L10N.set_language(language)
  menu.show_play()
  check(menu.next_uncleared_stage()==4,"Continue finds first uncleared unlocked stage")
  menu.continue_campaign()
  check(menu.current_screen=="briefing" and menu.mode=="campaign" and menu.selected_stage==4 and menu.difficulty==0 and menu.commander==1,"Continue preserves officer/difficulty")
  menu.show_stages()
  var card:=find_stage(menu,1)
  check(is_instance_valid(card) and card.size.x>=60 and card.size.y>=45,"stage card touch dimensions")
  labels_fit(card)
  check(card.get_children().any(func(n):return n is Label and n.text.contains("01:12") and n.text.contains("36382")),"best time and score")
  check(card.get_children().any(func(n):return n is Label and n.text=="★★★"),"cleared stars")
  labels_fit(find_stage(menu,2))
  check(find_stage(menu,10).disabled,"locked stage stays disabled")
 var before: String=menu.backup_text()
 var import_data: Dictionary=JSON.parse_string(before)
 check(import_data.iron_tide==2,"backup v2")
 import_data.credits=9876
 import_data.ratings["0:4"]=3
 import_data.records.totals.battles=77
 check(menu.apply_backup(import_data) and menu.credits==9876 and menu.record_totals.battles==77,"import v2 and records")
 var snapshot: Dictionary=menu.undo_import.duplicate(true)
 var invalid: Dictionary=import_data.duplicate(true)
 invalid.ratings["0:4"]=4
 check(not menu.apply_backup(invalid) and menu.credits==9876 and menu.undo_import==snapshot,"bad rating leaves save and undo intact")
 invalid=import_data.duplicate(true)
 invalid.records.stages["9:500"]={"best_stars":3,"best_time_ms":15,"best_score":500,"clears":1}
 check(not menu.apply_backup(invalid) and menu.undo_import==snapshot,"reject invalid record key")
 invalid=import_data.duplicate(true)
 invalid.records.stages["0:1"].best_time_ms=-1
 check(not menu.apply_backup(invalid),"reject negative best time")
 invalid=import_data.duplicate(true)
 invalid.records.totals.battles=1.5
 check(not menu.apply_backup(invalid),"reject non-integral totals")
 menu.record_totals.battles=0
 menu.read_save()
 check(menu.credits==9876 and menu.record_totals.battles==77 and menu.undo_import==snapshot,"disk snapshot persists")
 check(menu.restore_last_import() and menu.credits==1723 and menu.record_totals.battles==6 and menu.undo_import.is_empty(),"undo restores prior save and consumes snapshot")
 check(not menu.restore_last_import(),"undo one use")
 var old: Dictionary=JSON.parse_string(before)
 old.iron_tide=1
 old.erase("records")
 check(menu.apply_backup(old) and menu.record_stages.is_empty(),"legacy backup without records")
 check(menu.restore_last_import(),"undo legacy import")
 # Old settings retain both valid sliders and no third mixer entry.
 check(menu.audio_mix.size()==2 and AUDIO.MIX_NAMES.size()==2,"two audio levels")
 menu.mode="campaign"
 menu.selected_stage=4
 menu.start_battle()
 var b=menu.battle
 b.set_process(false)
 check(CHECKPOINT.valid(b.saved_checkpoint),"initial battle checkpoint exists")
 b.cash=333
 b.elapsed=12.5
 menu.write_save()
 var cp: Dictionary=b.saved_checkpoint.duplicate(true)
 b.cash=17
 b.elapsed=19
 b.open_more()
 check(b.checkpoint_button.visible,"checkpoint button shown")
 b.next_button.pressed.emit()
 check(b.safety_open() and b.paused and not b.more_cover.visible,"Restart opens modal and pauses")
 check(b.safety_confirm.size.y>=45 and b.safety_cancel.size.y>=45,"confirm/cancel touch targets")
 labels_fit(b.safety_heading.get_parent())
 b.handle_back()
 check(not b.safety_open() and b.more_cover.visible and not b.paused and b.cash==17 and b.elapsed==19,"Back cancels dialog; keeps battle")
 b.difficulty_button.pressed.emit()
 check(b.safety_open() and b.safety_kind=="leave","Leave opens confirmation")
 b.safety_cancel.pressed.emit()
 check(is_instance_valid(menu.battle) and not b.paused,"Cancel keeps battle alive")
 b.checkpoint_button.pressed.emit()
 check(b.safety_open() and b.safety_kind=="checkpoint","Restore also confirms")
 menu.write_save()
 check(b.saved_checkpoint==cp,"saving during modal preserves prior rollback point")
 b.safety_confirm.pressed.emit()
 check(b.paused and b.cash==333 and b.elapsed==12.5 and not b.safety_open(),"checkpoint restores exact saved values and pauses")
 b.open_more()
 b.next_button.pressed.emit()
 b.safety_confirm.pressed.emit()
 check(b.elapsed==0 and not b.paused and not b.safety_open() and CHECKPOINT.valid(b.saved_checkpoint),"confirm restarts battle and updates checkpoint")
 b.open_more()
 b.difficulty_button.pressed.emit()
 b.safety_confirm.pressed.emit()
 await process_frame
 await process_frame
 check(not is_instance_valid(menu.battle),"confirm leaves battle")
 var cfg:=ConfigFile.new()
 cfg.load(menu.SAVE)
 check(not cfg.has_section_key("session","active_battle"),"leave clears checkpoint")
 menu.queue_free()
 await process_frame
 await process_frame
 print("Campaign safety checks: ",checks," assertions, ",failures," failures")
 quit(1 if failures else 0)
