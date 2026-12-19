extends SceneTree
const AUDIO=preload("res://battle_audio.gd")
const ATM=preload("res://battle_atmosphere.gd")

func _initialize():
 call_deferred("test")

func peak_and_rms(stream: AudioStreamWAV) -> Vector2:
 var peak:=0.0
 var squares:=0.0
 for i in range(0,stream.data.size(),2):
  var sample: float=float(stream.data.decode_s16(i))/32768.0
  peak=maxf(peak,absf(sample))
  squares+=sample*sample
 return Vector2(peak,sqrt(squares/float(stream.data.size()/2)))

func test():
 var a=ATM.new()
 for reduced in [false,true]:
  a.reset(330.0,0,1,reduced)
  for i in range(100): a.blast_wave(Vector2(500,310.0),20.0,false)
  assert(a.shocks.size()==(10 if reduced else ATM.SHOCK_LIMIT))
  a.blast_wave(Vector2(500,310.0),104.0,false)
  assert(a.shocks.any(func(q):return q.size==104.0),"large explosions replace weak waves")
  a.step(0.0)
  assert(a.shocks[0].age==0.0)
  for i in range(90): a.step(.033)
  assert(not a.busy())
  a.blast_wave(Vector2(500,332),36.0,true)
  assert(a.shocks[0].water)
  a.reset(330.0,0,1,reduced)
  assert(not a.busy())
 for key in AUDIO.BAKED:
  for variant in range(3 if key in AUDIO.VARIED else 1):
   var path: String="res://assets/combat_audio/%s_%d.wav"%[key,variant]
   assert(ResourceLoader.exists(path),"missing pre-rendered audio: "+path)
   assert(AUDIO.get_cue(key,variant).format==AudioStreamWAV.FORMAT_16_BITS)
 var blast:=AUDIO.get_cue("blast")
 var stats:=peak_and_rms(blast)
 assert(blast.get_length()>1.4 and stats.x>.55 and stats.x<=.92 and stats.y>.10)
 for key in ["sink","deck_hit","deep_burst","impact"]:
  var strength:=peak_and_rms(AUDIO.get_cue(key))
  assert(strength.x>.2 and strength.x<=.92 and strength.y>.035,"cue is not silent or clipped: "+key)
 assert(AUDIO.get_cue("blast",1).data!=blast.data)
 AUDIO.set_mix([.72,.90,.85])
 var bus:=AudioServer.get_bus_index("IronEffects")
 assert(AudioServer.get_bus_effect_count(bus)==1 and AudioServer.get_bus_effect(bus,0) is AudioEffectLimiter)
 AUDIO.set_mix([.72,.50,.85])
 assert(AudioServer.get_bus_effect_count(bus)==1,"settings changes must not duplicate limiter")
 var b=load("res://Main.tscn").instantiate()
 b.configured=true
 b.muted=true
 b.hacked_mode=true
 root.add_child(b)
 b.set_process(false)
 b.add_impact(Vector2(b.FIELD-40.0,b.SEA-15),b.FX_DECK_BLAST,43.0,.8)
 assert(b.effects.is_empty(),"off-camera events must not fill the visible effect pool")
 for i in range(b.MAX_DRAW_IMPACTS): b.add_impact(Vector2(480,b.SEA-10),b.FX_MACHINE_GUN,5.0,.18)
 b.add_impact(Vector2(480,b.SEA-15),b.FX_DECK_BLAST,85.0,.8)
 assert(b.effects.size()==b.MAX_DRAW_IMPACTS and b.effects.any(func(e):return e.size==85.0),"large blast replaces a minor saturated effect")
 assert(b.atmosphere.shocks.size()==2)
 var age: float=b.atmosphere.shocks[0].age
 b.paused=true
 b._process(.05)
 assert(b.atmosphere.shocks[0].age==age)
 b.restart(false)
 assert(b.atmosphere.shocks.is_empty())
 b.queue_free()
 print("Explosion feedback checks passed: air and water waves, caps, pause, reset, PCM peak/RMS, variants and limiter. Blast peak/RMS ",stats)
 quit()
