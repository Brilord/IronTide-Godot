extends RefCounted
# Original arcade sound design synthesized from noise, filters, and musical oscillators.
const SAMPLE_RATE=22050
const DURATIONS={"ping":.64,"engine":1.70,"deck_hit":.78,"water_miss":.92,"deep_burst":1.18,"splash":.69,"impact":.82,"blast":1.48,"heavy":1.12,"cannon":.50,"rapid":.27,"torpedo":.49,"flak":.38,"drop":.48,"sink":2.65,"sea":6.0,"storm":6.0}
const VARIED=["blast","deck_hit","water_miss","deep_burst","splash","impact","heavy","cannon","rapid","torpedo","drop","flak"]
const BAKED=["blast","deck_hit","deep_burst","water_miss","impact","heavy","sink"]
const MIX_NAMES=["IronMusic","IronEffects","IronComms"]
const LOOPS=["sea","storm","engine"]
static var samples: Dictionary={}
static var volumes: Array[float]=[0.72,0.90,0.85]
static var duck_db: float=0.0

static func set_mix(mix: Array,muted: bool=false):
 for i in range(3):
  if AudioServer.get_bus_index(MIX_NAMES[i])==-1:
   AudioServer.add_bus()
   var bus: int=AudioServer.bus_count-1
   AudioServer.set_bus_name(bus,MIX_NAMES[i])
  if i<mix.size(): volumes[i]=clampf(float(mix[i]),0.0,1.0)
  var idx: int=AudioServer.get_bus_index(MIX_NAMES[i])
  if i==1 and AudioServer.get_bus_effect_count(idx)==0:
   # Guard against clipping when multiple loud impacts play simultaneously.
   var limiter:=AudioEffectLimiter.new()
   limiter.ceiling_db=-1.5
   limiter.threshold_db=-3.0
   AudioServer.add_bus_effect(idx,limiter)
  AudioServer.set_bus_volume_db(idx,linear_to_db(maxf(volumes[i],.0001))-(duck_db if i==0 else 0.0))
  AudioServer.set_bus_mute(idx,muted or volumes[i]<=.001)

static func duck(db: float):
 duck_db=clampf(db,0.0,12.0)
 var bus: int=AudioServer.get_bus_index(MIX_NAMES[0])
 if bus>=0: AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(volumes[0],.0001))-duck_db)

static func get_cue(key: String,variant: int=0) -> AudioStreamWAV:
 variant=posmod(variant,3) if key in VARIED else 0
 var id: String=key+str(variant)
 if samples.has(id): return samples[id]
 if key in BAKED:
  var path: String="res://assets/combat_audio/%s_%d.wav"%[key,variant]
  if ResourceLoader.exists(path):
   var baked:=load(path) as AudioStreamWAV
   if baked!=null:
    samples[id]=baked
    return baked
 var stream: AudioStreamWAV=synthesize(key,variant)
 samples[id]=stream
 return stream

static func synthesize(key: String,variant: int=0) -> AudioStreamWAV:
 variant=posmod(variant,3) if key in VARIED else 0
 var duration: float=DURATIONS[key]
 var buffer=PackedByteArray()
 var count: int=int(duration*SAMPLE_RATE)
 buffer.resize(count*2)
 var noise=RandomNumberGenerator.new()
 noise.seed=17341+variant*2117+key.length()*33
 var low: float=0.0
 var slow: float=0.0
 var pitch: float=1.0+float(variant-1)*.055
 var looped: bool=key in LOOPS
 for i in range(count):
  var t: float=float(i)/SAMPLE_RATE
  var phase: float=t/duration
  var env: float=minf(1.0,t*260.0)*pow(1.0-phase,1.18)
  var raw: float=noise.randf_range(-1.0,1.0)
  low=lerpf(low,raw,.19)
  slow=lerpf(slow,low,.045)
  var snap: float=raw-low
  var wave: float=0.0
  match key:
   "heavy":
    var chest: float=sin(TAU*pitch*(55*t-15*t*t))*.47*exp(-t*4.0)+sin(TAU*pitch*(109*t-26*t*t))*.27*exp(-t*8)
    var tail: float=slow*.65*exp(-t*2.1)+(low*.27+snap*.18)*exp(-t*24)
    wave=chest+tail
   "cannon":
    wave=sin(TAU*pitch*(124*t-41*t*t))*.34*exp(-t*11)+(low*.7+snap*.30)*exp(-t*13)+slow*.33*exp(-t*5)
   "rapid":
    for j in range(4):
     var pulse: float=t-(.033+variant*.003)*j
     if pulse>=0.0:
      wave+=(snap*.39+low*.15+sin(TAU*pitch*410*pulse)*.16)*exp(-pulse*102.0)
   "torpedo":
    wave=(low*.48+snap*.091)*sin(PI*phase)*exp(-t*3.5)+sin(TAU*pitch*(132*t+48*t*t))*.19*exp(-t*6)
   "flak":
    wave=(snap*.38+low*.23+sin(TAU*pitch*170*t)*.13)*exp(-t*24)+slow*.27*exp(-t*8.1)
   "drop":
    wave=sin(TAU*pitch*(615*t-365*t*t))*.16*sin(PI*phase)+low*.28*phase
   "ping":
    var echo: float=maxf(0.0,t-.18)
    wave=sin(t*TAU*820)*exp(-t*8)*.36
    if t>.18: wave+=sin(echo*TAU*665)*exp(-echo*11)*minf(1.0,echo*120)*.16
   "splash":
    var wash: float=(low*.90+snap*.21)*sin(PI*pow(phase,.69))
    wave=wash+slow*.20+sin(t*TAU*(108-39*phase))*.10*exp(-t*9.6)
   "blast":
    # Layered cinematic smack, audible mid-bass, low pressure wave and reverberant tail.
    var boom: float=sin(TAU*pitch*(70.0*t-13.0*t*t))*.84*exp(-t*4.2)
    var body: float=sin(TAU*pitch*(143.0*t-32.0*t*t))*.50*exp(-t*6.4)
    var crack: float=(snap*.95+low*.72)*exp(-t*25.0)
    var thunder: float=(slow*1.3+low*.48)*exp(-t*2.4)
    var echo: float=maxf(0.0,t-.16)
    wave=boom+body+crack+thunder
    if t>.16: wave+=(sin(TAU*pitch*(89.0*echo-21.0*echo*echo))*.18+slow*.30)*exp(-echo*4.6)*minf(1.0,echo*65.0)
   "impact":
    var ring: float=sin(t*TAU*574*pitch)+sin(t*TAU*906*pitch)*.43
    wave=ring*.19*exp(-t*10)+(low*.75+snap*.78)*exp(-t*22)+sin(TAU*pitch*(122*t-28*t*t))*.55*exp(-t*7)+slow*.62*exp(-t*4)
   "deck_hit":
    var steel: float=sin(TAU*pitch*714*t)+.56*sin(TAU*pitch*1143*t)+.23*sin(TAU*pitch*1778*t)
    wave=steel*.20*exp(-t*12)+(snap*.73+low*.56)*exp(-t*28)+sin(TAU*pitch*(150*t-33*t*t))*.46*exp(-t*7.0)+sin(TAU*pitch*(72*t-13*t*t))*.62*exp(-t*5.0)+slow*.55*exp(-t*3.7)
   "water_miss":
    var spray: float=sin(PI*pow(phase,.52))
    wave=.62*sin(TAU*pitch*(140*t-54*t*t))*exp(-t*17)+(low*.98+snap*.41)*spray*exp(-t*2)+slow*.55*exp(-t*4)
   "deep_burst":
    var rumble: float=sin(TAU*pitch*(97*t-34*t*t))+.48*sin(TAU*pitch*(171*t-48*t*t))
    var swell: float=minf(1.0,t*42)*exp(-t*6)
    wave=(rumble*.61+slow*1.14)*swell+sin(TAU*pitch*(54.0*t-8.0*t*t))*.72*exp(-t*4.2)*minf(1.0,t*56.0)
    wave+=.25*low*exp(-t*4)*pow(absf(sin(TAU*6*t)),4)
   "sink":
    for mark in [0.0,.30,.74,1.24]:
     var d: float=t-mark
     if d>=0.0: wave+=(sin(TAU*(62*d-11*d*d))*.64+sin(TAU*(126*d-25*d*d))*.36+slow*.84+snap*.35*exp(-d*24.0))*exp(-d*5.0)*minf(1.0,d*160)
    var slow_creak: float=sin(TAU*(170.0*t-23*t*t)+.39*sin(TAU*4.5*t))
    wave+=.14*slow_creak*sin(PI*phase)+.31*low*phase
   "engine":
    wave=(sin(TAU*phase*84.0)*.33+sin(TAU*phase*168.0)*.14+sin(TAU*phase*252.0)*.055)*(.77+.23*sin(TAU*phase*7.0))+slow*.23
   "sea","storm":
    var swell: float=.56+.34*sin(TAU*phase*2+.6)+.10*sin(TAU*phase*3)
    wave=(slow*.52+low*.23+snap*.025)*swell
    if key=="storm": wave=wave*1.43+sin(TAU*phase*144)*.055*sin(TAU*phase*2)
  if looped:
   env=minf(1.0,minf(t*40.0,(duration-t)*40.0))
  if key in ["blast","sink","deck_hit","impact","deep_burst"]:
   wave=tanh(wave*1.38)*.98
  buffer.encode_s16(i*2,int(clampf(wave*env,-.91,.91)*32767.0))
 var stream=AudioStreamWAV.new()
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate=SAMPLE_RATE
 stream.data=buffer
 if looped:
  stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
  stream.loop_begin=0
  stream.loop_end=count-1
 return stream
