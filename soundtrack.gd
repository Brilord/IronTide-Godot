extends Node
## A single, persistent soundtrack transport. Scene changes ramp one player,
## not two copies of the same track; only an explicit battle replay seeks to zero.
const AUDIO=preload("res://battle_audio.gd")
const TRACK_PATH="res://assets/audio/iron_tide_steel_horizon.ogg"
const MENU_DB=-16.0
const BATTLE_DB=-9.0
const FADE_DB_PER_SECOND=12.0

signal suspension_changed(suspended: bool)

var player: AudioStreamPlayer
var transport_started=false
var menu_id: int=0
var battle_id: int=0
var battle_paused=false
var mute_all=false
var focus_lost=false
var application_paused=false
var suspended=false
var target_db=MENU_DB

func _ready():
 process_mode=Node.PROCESS_MODE_ALWAYS
 AUDIO.set_mix(AUDIO.volumes)
 player=AudioStreamPlayer.new()
 player.name="SteelHorizon"
 var stream: AudioStreamOggVorbis=(load(TRACK_PATH) as AudioStreamOggVorbis).duplicate()
 stream.loop=true
 stream.loop_offset=0.0
 player.stream=stream
 player.bus="IronMusic"
 player.volume_db=MENU_DB
 add_child(player)
 refresh_suspension()

func enter_menu(owner: Node):
 menu_id=owner.get_instance_id()
 if battle_id==0:
  target_db=MENU_DB
  ensure_playing()
  apply_pause()

func enter_battle(owner: Node):
 var id:=owner.get_instance_id()
 var replay: bool=battle_id==id
 battle_id=id
 battle_paused=false
 target_db=BATTLE_DB
 if replay:
  stop_transport()
  player.volume_db=-24.0
 ensure_playing()
 apply_pause()

func leave_battle(owner: Node):
 if battle_id!=owner.get_instance_id(): return
 battle_id=0
 battle_paused=false
 AUDIO.duck(0.0)
 if menu_id!=0 and is_instance_id_valid(menu_id):
  target_db=MENU_DB
  ensure_playing()
  apply_pause()
 else:
  stop_transport()

func leave_menu(owner: Node):
 if menu_id!=owner.get_instance_id(): return
 menu_id=0
 if battle_id==0: stop_transport()

func set_settings(mix: Array, muted: bool):
 mute_all=muted
 AUDIO.set_mix(mix,muted)
 if battle_id!=0 or menu_id!=0: ensure_playing()
 apply_pause()

func set_battle_paused(owner: Node, value: bool):
 if battle_id!=owner.get_instance_id(): return
 battle_paused=value
 ensure_playing()
 apply_pause()

func ensure_playing():
 if not is_instance_valid(player) or mute_all or suspended or battle_paused: return
 if not transport_started:
  player.stream_paused=false
  player.play()
  transport_started=true

func stop_transport():
 if is_instance_valid(player) and player.is_inside_tree():
  player.stream_paused=false
  player.stop()
 transport_started=false

func apply_pause():
 if is_instance_valid(player) and transport_started:
  player.stream_paused=suspended or battle_paused or mute_all

func refresh_suspension():
 var next: bool=focus_lost or application_paused or (is_inside_tree() and get_tree().paused)
 if next==suspended: return
 suspended=next
 if menu_id!=0 or battle_id!=0: ensure_playing()
 apply_pause()
 suspension_changed.emit(suspended)

func _notification(what: int):
 match what:
  NOTIFICATION_APPLICATION_FOCUS_OUT: focus_lost=true
  NOTIFICATION_APPLICATION_FOCUS_IN: focus_lost=false
  NOTIFICATION_APPLICATION_PAUSED: application_paused=true
  NOTIFICATION_APPLICATION_RESUMED: application_paused=false
  _: return
 refresh_suspension()

func _process(delta: float):
 refresh_suspension()
 if suspended or battle_paused or mute_all or not player.playing: return
 player.volume_db=move_toward(player.volume_db,target_db,delta*FADE_DB_PER_SECOND)

func _exit_tree():
 stop_transport()
