extends RefCounted

# Weather changes every two game hours. A saved offset fixes the forecast
# across level changes, while the storm timer can override any front.
const NAMES=["Ясно","Облачно","Снег","Туман"]
# Cloud cover, snowfall, mist, wind in m/s.
const FRONTS=[Vector4(.08,0.,0.,2.),Vector4(.77,0.,.08,6.),Vector4(.96,1.,.15,10.),Vector4(.63,0.,1.,1.5)]
const PATTERN=[0,1,2,1,3,0,2,3,1,0,3,2,1,0,2,1,3]
var hour=0.
var daylight=0.
var sunset=0.
var sky_direction=Vector3.UP
var moon_direction=Vector3.UP
var cover=0.
var snow=0.
var mist=0.
var wind=0.
var storm=0.
var temperature=0.
var cooling=1.
var phase=""
var condition=""
var clock=""
var forecast=""

func advance(g,dt):
	var d=g.ops.data
	if not g.tutorial and dt>0.:
		if d.storm>0.:
			d.storm=maxf(0.,d.storm-dt)
			if d.storm==0.:
				d.weather_wait=randf_range(125.,255.)
				if g.outdoors(): g.notify("Метель стихла")
		else:
			d.weather_wait-=dt
			if d.weather_wait<=0.:
				d.storm_length=randf_range(30.,58.)
				d.storm=d.storm_length
				if g.outdoors(): g.notify("Надвигается метель   /   Снизьте скорость, ищите укрытие")
	sample(g.s,d)

func sample(s,d):
	var minutes=fposmod(s.time,1440.)
	hour=minutes/60.
	clock="%02d∶%02d"%[int(hour),int(minutes)%60]
	phase="Ночь"
	if hour>=7. and hour<9.: phase="Рассвет"
	elif hour>=9. and hour<15.: phase="День"
	elif hour>=15. and hour<17.: phase="Закат"
	var solar=(hour-12.)*PI/12.
	var altitude=.78*(cos(solar)-.5)
	daylight=smoothstep(-.17,.17,altitude)
	sunset=1.-smoothstep(.01,.23,absf(altitude))
	var bearing=solar*1.28
	sky_direction=Vector3(-sin(bearing)*cos(altitude),sin(altitude),cos(bearing)*cos(altitude))
	moon_direction=Vector3(-sin(solar),.45-.18*cos(solar),cos(solar)).normalized()
	var absolute=(s.day-1)*1440.+s.time
	var index=posmod(floori(absolute/120.)+d.sky_seed,PATTERN.size())
	var current=PATTERN[index]
	var upcoming=PATTERN[(index+1)%PATTERN.size()]
	var blend=smoothstep(94.,120.,fposmod(minutes,120.))
	var front=FRONTS[current].lerp(FRONTS[upcoming],blend)
	storm=smoothstep(0.,8.,minf(d.storm,d.storm_length-d.storm))
	cover=lerpf(front.x,1.,storm)
	snow=lerpf(front.y,1.,storm)
	mist=front.z
	wind=lerpf(front.w,22.,storm)*(1.+.08*sin(absolute*.17))
	var air_mass=3.8*sin(absolute*.0021+float(d.sky_seed))
	temperature=clampf(-31.+air_mass+8.5*cos((hour-14.)*PI/12.)+cover*(2.-daylight*4.)-storm*7.,-50.,-16.)
	cooling=clampf((5.-temperature)/43.+wind*.022,.69,1.72)*(1.+storm*.95)
	condition="Метель" if storm>.22 else NAMES[upcoming if blend>.5 else current]
	forecast="К %02d∶00   %s"%[(int(hour/2.)*2+2)%24,NAMES[upcoming].to_lower()]
	if d.storm>0.: forecast="Метель ещё около %d мин."%ceili(d.storm*1.4)
	elif d.weather_wait*1.4<120.-fposmod(minutes,120.): forecast="Метель примерно через %d мин."%ceili(d.weather_wait*1.4)

func summary():
	return "%s   •   %s   %.0f °C"%[phase,condition,temperature]
