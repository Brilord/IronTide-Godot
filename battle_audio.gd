extends RefCounted
# Original synthesized arcade sound cues. No recordings or external assets.
const SAMPLE_RATE=22050
const DURATIONS={"ping":0.54,"engine":1.10,"splash":0.48,"impact":0.42}
static var samples: Dictionary={}

static func get_cue(key: String) -> AudioStreamWAV:
 if samples.has(key): return samples[key]
 var duration: float=DURATIONS[key]
 var buffer=PackedByteArray()
 var count: int=int(duration*SAMPLE_RATE)
 buffer.resize(count*2)
 var noise=RandomNumberGenerator.new()
 noise.seed=89914
 var low: float=0.0
 var pulse: float=0.0
 for i in range(count):
  var t: float=float(i)/SAMPLE_RATE
  var phase: float=t/duration
  var env: float=minf(1.0,t*160)*pow(1.0-phase,1.5)
  var fuzz: float=noise.randf_range(-1.0,1.0)
  low=lerpf(low,fuzz,0.13)
  var wave: float=0.0
  match key:
   "ping":
    var echo: float=maxf(0.0,t-.17)
    wave=sin(t*TAU*820)*exp(-t*9)*.40
    if t>.17:
     wave+=sin(echo*TAU*665)*exp(-echo*12)*minf(1.0,echo*180)*.19
   "engine":
    pulse+=TAU*(46.0+19.0*sin(PI*phase))/SAMPLE_RATE
    wave=(sin(pulse)*.30+sin(pulse*2.0)*.095+sin(pulse*3.0)*.035+low*.15)*(0.62+.38*sin(TAU*phase*5.0))*pow(sin(PI*phase),.55)
   "splash":
    wave=low*.58+fuzz*.085+sin(t*TAU*(150-70*phase))*.12*exp(-t*12)
   "impact":
    wave=sin(t*TAU*(107-39*phase))*.43*exp(-t*7)+fuzz*.22*exp(-t*22)+low*.36
  buffer.encode_s16(i*2,int(clampf(wave*env,-.90,.90)*32767.0))
 var stream=AudioStreamWAV.new()
 stream.format=AudioStreamWAV.FORMAT_16_BITS
 stream.mix_rate=SAMPLE_RATE
 stream.data=buffer
 samples[key]=stream
 return stream
