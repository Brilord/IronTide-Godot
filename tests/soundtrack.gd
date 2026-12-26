extends SceneTree
const TRACK="res://assets/audio/iron_tide_steel_horizon.ogg"
const AUDIO=preload("res://battle_audio.gd")
const OBJ=preload("res://objectives.gd")
var checks=0
var failures=0

func _initialize():
 call_deferred("run")

func check(ok: bool,why: String):
 checks+=1
 if not ok:
  failures+=1
  push_error("Soundtrack check failed: "+why)

func music_count(node: Node) -> int:
 var count: int=1 if node is AudioStreamPlayer and node.bus=="IronMusic" else 0
 for child in node.get_children(): count+=music_count(child)
 return count

func wait_audio(seconds: float):
 await create_timer(seconds,true,false,true).timeout

func run():
 var track: AudioStream=load(TRACK)
 check(FileAccess.file_exists(TRACK),"OGG source exists")
 check(track is AudioStreamOggVorbis and track.get_length()>65.0 and track.get_length()<67.0,"real 66s Vorbis resource")
 check(track.loop and is_zero_approx(track.loop_offset),"native imported loop from zero")
 var music=root.get_node("Soundtrack")
 var player: AudioStreamPlayer=music.player
 var player_id: int=player.get_instance_id()
 check(player.stream is AudioStreamOggVorbis and player.stream.loop and player.bus=="IronMusic","runtime type, loop, bus")
 var menu=load("res://Campaign.tscn").instantiate()
 root.add_child(menu)
 menu.muted=false
 menu.audio_mix=[.72,.90]
 menu.low_power=false
 music.set_settings(menu.audio_mix,false)
 await wait_audio(.20)
 check(music_count(root)==1 and player.playing and not player.stream_paused,"single active menu player")
 check(player.get_playback_position()>0.0,"actual headless playback advances")
 var bus: int=AudioServer.get_bus_index("IronMusic")
 var label=Label.new()
 menu.set_mix_level(38.0,0,label)
 check(is_equal_approx(AudioServer.get_bus_volume_db(bus),linear_to_db(.38)),"Music slider uses bus gain")
 menu.set_mix_level(0.0,0,label)
 check(AudioServer.is_bus_mute(bus),"zero slider mutes music")
 menu.set_mix_level(72.0,0,label)
 check(not AudioServer.is_bus_mute(bus),"raising slider unmutes music")
 player.seek(6.0)
 await wait_audio(.08)
 menu.toggle_audio_here()
 await wait_audio(.10)
 var mute_position: float=player.get_playback_position()
 check(player.stream_paused,"Mute All pauses the music transport")
 for name in AUDIO.MIX_NAMES: check(AudioServer.is_bus_mute(AudioServer.get_bus_index(name)),"Mute All: "+name)
 menu.set_mix_level(42.0,0,label)
 check(AudioServer.is_bus_mute(bus),"slider changes cannot override Mute All")
 menu.toggle_audio_here()
 await wait_audio(.10)
 check(not player.stream_paused and not AudioServer.is_bus_mute(bus),"unmute restores playback")
 check(player.get_playback_position()>=mute_position-.07,"unmute does not reset position")
 check(is_equal_approx(AudioServer.get_bus_volume_db(bus),linear_to_db(.42)),"unmute restores last slider value")
 label.free()
 menu.preview_effect()
 await wait_audio(.24)
 check(is_zero_approx(AUDIO.duck_db) and menu.preview_player.bus=="IronEffects","effect preview leaves music volume unchanged")
 music.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 check(player.stream_paused and menu.preview_player.stream_paused,"menu focus loss pauses music and preview")
 music.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 check(not player.stream_paused and not menu.preview_player.stream_paused,"menu focus return resumes")
 menu.stop_preview()
 check(is_zero_approx(AUDIO.duck_db),"preview cleanup clears ducking")
 # Move near the actual end of the track and verify the decoder wraps without a
 # finished callback or replacement instance. No 66-second test wait needed.
 player.seek(track.get_length()-.20)
 await wait_audio(.6)
 check(player.playing and player.get_playback_position()<2.0,"native decoder wraps at end")
 check(player.get_instance_id()==player_id and music_count(root)==1,"same player after loop")
 menu.opened.fill(100)
 menu.selected_stage=3
 menu.mode="campaign"
 player.seek(12.0)
 await wait_audio(.08)
 var menu_position: float=player.get_playback_position()
 menu.start_battle()
 var b=menu.battle
 b.set_process(false)
 await wait_audio(.15)
 check(player.get_playback_position()>=menu_position-.1,"menu to battle retains track position")
 check(music.target_db==music.BATTLE_DB and player.volume_db>music.MENU_DB,"continuous louder battle transition")
 check(music.battle_id==b.get_instance_id() and music_count(root)==1,"battle owns same music player")
 check(b.ambience.playing and b.engines.playing,"standard sea and engine ambience")
 b.pause_button.pressed.emit()
 await wait_audio(.12)
 var frozen: float=player.get_playback_position()
 var sea_frozen: float=b.ambience.get_playback_position()
 await wait_audio(.20)
 check(b.paused and player.stream_paused and b.ambience.stream_paused and b.engines.stream_paused,"Pause button suspends all loops")
 check(absf(player.get_playback_position()-frozen)<.07 and absf(b.ambience.get_playback_position()-sea_frozen)<.07,"paused transports stay at same position")
 b.pause_button.pressed.emit()
 await wait_audio(.20)
 check(not b.paused and not player.stream_paused and player.get_playback_position()>frozen+.04,"Resume advances from frozen position")
 b.radio("air",true)
 await wait_audio(.10)
 b.update_audio(.20)
 check(b.radio_card.visible and b.radio_text.text.length()>0 and is_zero_approx(AUDIO.duck_db),"officer tips are written and leave music unchanged")
 b.toggle_radio()
 check(not b.radio_card.visible and not b.radio_enabled,"tips can be disabled")
 b.toggle_radio()
 check(b.radio_enabled,"tips can be enabled")
 b.elapsed=6.0
 b.last_cues["ping"]=b.elapsed
 b.update_audio(.20)
 check(is_equal_approx(AUDIO.duck_db,3.0),"sonar cue still briefly emphasizes effects")
 b.elapsed+=.5
 b.update_audio(.60)
 check(is_zero_approx(AUDIO.duck_db),"sonar emphasis recovers")
 music.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 check(music.suspended and not b.active() and player.stream_paused and b.ambience.stream_paused,"focus loss suspends battle and loops")
 music.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 music.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 check(player.stream_paused and b.ambience.stream_paused,"focus gain cannot resume a backgrounded app")
 music.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(b.active() and not player.stream_paused and not b.ambience.stream_paused,"foreground resumes automatically")
 b.toggle_pause()
 music.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
 music.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
 check(b.paused and player.stream_paused and b.ambience.stream_paused,"background round trip preserves intentional pause")
 b.toggle_pause()
 paused=true
 await wait_audio(.10)
 check(player.stream_paused and b.ambience.stream_paused,"SceneTree pause also suspends")
 paused=false
 await wait_audio(.10)
 check(not player.stream_paused and not b.ambience.stream_paused,"SceneTree resume also resumes")
 player.seek(24.0)
 await wait_audio(.10)
 b.restart(false)
 await wait_audio(.1)
 check(player.get_playback_position()<2.0 and player.playing and not player.stream_paused,"restart resets once and plays")
 check(player.get_instance_id()==player_id and music_count(root)==1,"restart does not create players")
 b.request_menu()
 await process_frame
 await process_frame
 check(not is_instance_valid(menu.battle) and music.battle_id==0 and music.target_db==music.MENU_DB,"return stops battle ownership and fades to menu")
 check(player.playing and music_count(root)==1 and player.get_instance_id()==player_id,"return keeps one continuous menu player")
 # Enter through real campaign launch paths for every mode.
 for scenario in ["survival","classic","training","convoy","night","repair","range","fleet","boss","classic drill"]:
  match scenario:
   "survival": menu.launch_survival()
   "classic": menu.launch_classic_opening(0); menu.start_battle()
   "training": menu.launch_training()
   "convoy": menu.launch_drill(2,OBJ.CONVOY); menu.start_battle()
   "night": menu.launch_drill(6,OBJ.NIGHT); menu.start_battle()
   "repair": menu.launch_drill(7,OBJ.REPAIR); menu.start_battle()
   "range": menu.launch_sandbox(1,true)
   "fleet": menu.launch_fleet_drill()
   "boss": menu.launch_boss_drill(1); menu.start_battle()
   "classic drill": menu.launch_classic_drill(1); menu.start_battle()
  b=menu.battle
  b.set_process(false)
  await process_frame
  check(player.playing and music.battle_id==b.get_instance_id() and music_count(root)==1,scenario+" uses the same soundtrack")
  b.request_menu()
  await process_frame
  await process_frame
  check(music.battle_id==0 and music_count(root)==1,scenario+" cleans up battle audio")
 menu.toggle_low_power()
 menu.launch_training()
 b=menu.battle
 b.set_process(false)
 check(b.low_power and b.ambience.playing and not b.engines.playing and player.playing,"Battery Saver keeps music and sea, skips extra engine layer")
 check(music_count(root)==1 and Engine.max_fps==30,"Battery Saver preserves a single player and frame limit")
 b.request_menu()
 await process_frame
 await process_frame
 menu.toggle_audio_here()
 menu.launch_training()
 b=menu.battle
 b.set_process(false)
 check(player.stream_paused and AudioServer.is_bus_mute(bus) and not b.ambience.playing,"muted setting carries into battle")
 b.restart(false)
 check(not music.transport_started and not player.playing and AudioServer.is_bus_mute(bus) and music_count(root)==1,"muted replay stops transport and does not stack")
 b.request_menu()
 await process_frame
 await process_frame
 menu.toggle_audio_here()
 check(not player.stream_paused and player.playing,"return and unmute resumes the sole player")
 menu.queue_free()
 await process_frame
 await process_frame
 check(not player.playing and music_count(root)==1,"closing menu stops transport")
 # A directly launched Main.tscn also owns music, with no campaign parent.
 var solo=load("res://Main.tscn").instantiate()
 solo.configured=true
 solo.muted=false
 root.add_child(solo)
 solo.set_process(false)
 await wait_audio(.10)
 check(player.playing and music.battle_id==solo.get_instance_id() and music_count(root)==1,"standalone battle starts soundtrack")
 solo.queue_free()
 await process_frame
 await process_frame
 check(not player.playing and not music.transport_started,"standalone exit stops music")
 # Give the audio mixer a few ticks to release stopped playback resources.
 await wait_audio(.20)
 print("Soundtrack checks: %d assertions, %d failures."%[checks,failures])
 quit(1 if failures else 0)
