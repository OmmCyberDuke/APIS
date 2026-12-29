extends RefCounted

# A task provides a planar thorax position, heading and a step description.
# Distances are centimetres. The step clock includes a half step for
# setting off and a half step for gathering both tripods at the destination.
var point:=Vector2.ZERO
var theta:=0.
var phase:=-1.
var stroke:=Vector4.ZERO
var count:=-1
const STRIDE:=.166
const BALANCE:=.158

func park(p:Vector2,a:float,nod:=0.):
	point=p
	theta=a
	phase=-1.
	count=-1
	stroke=Vector4(.0,.0,.0,nod)

func clock(t:float,quantum:int)->float:
	count=quantum
	var u:=clampf(t,0.,1.)
	# The middle part of a crossing has nearly constant ground speed.
	var w:=u*u*(3.-2.*u)
	phase=(.554*u+.446*w)*float(count+1)
	# Smooth the first and last exchanges while keeping the foot clock
	# coupled to the exact displacement used for the thorax.
	var r:=clampf(phase-.5,.0,count)
	return r/float(count)

func line(p:Vector2,a:float,d:float,u:float,size:float,reference:=.0):
	var n:=maxi(1,roundi(absf(d)/(STRIDE*size)))
	var progress:=clock(u,n)
	point=p+Vector2.from_angle(a)*(d*progress+reference)
	theta=a
	stroke=Vector4(d/(n*size),.0,.0,.0)

func turn(p:Vector2,a:float,d:float,u:float,size:float,side:float,reference:=.0):
	var n:=maxi(1,ceili(absf(d)/.255))
	theta=a+clock(u,n)*d
	point=p+Vector2.from_angle(theta)*reference
	stroke=Vector4(.0,side*d/float(n),reference/size,.0)

func glance(p:Vector2,a:float,u:float,size:float,side:float,angle:float,pivot:float):
	if u<.13:turn(p,a,angle,u/.13,size,side,pivot)
	elif u<.415:park(p+Vector2.from_angle(a+angle)*pivot,a+angle)
	elif u<.586:turn(p,a+angle,-angle,(u-.415)/.171,size,side,pivot)
	else:park(p+Vector2.from_angle(a)*pivot,a)

func board_guard(p:Vector2,a:float,now:float,seed:float,size:float,lookout:bool):
	var cycle:=fposmod(now*(.142+.021*sin(seed*1.16))+seed*.317+.71,1.)
	glance(p,a,cycle,size,1.,.207 if lookout else .228*sin(seed*6.67),0.)

func patrol(p:Vector2,a:float,length:float,now:float,seed:float,size:float,side:float,ground:bool):
	var step_time:=length/(1.59+.47*sin(seed*1.12))+.148
	var pivot_time:=1.36+.172*sin(seed*2.35)
	var look:=1.93+.97*cos(seed*.76)
	var rest:=1.51+.70*sin(seed+2.03)
	if ground:
		pivot_time*=.867
		look*=.747
		rest*=.61
	else:
		step_time*=1.24
		rest*=1.41
	var total:=2.17*step_time+2.*pivot_time+look+rest
	var t:=fposmod(now+total*fposmod(seed*.6191,1.),total)
	var bend:=PI if cos(seed*1.738)>0. else -PI
	var start:=p-Vector2.from_angle(a)*(.5*length)
	var finish:=p+Vector2.from_angle(a)*(.5*length)
	var k:=BALANCE*size
	if t<step_time:
		line(start,a,length,t/step_time,size,k)
		return
	t-=step_time
	if t<look:
		var dab:=smoothstep(.0,.29*look,t)*(1.-smoothstep(.57*look,look,t))
		park(finish+Vector2.from_angle(a)*k,a,dab*(.325 if ground else .716))
		return
	t-=look
	if t<pivot_time:
		turn(finish,a,bend,t/pivot_time,size,side,k)
		return
	t-=pivot_time
	if t<step_time*1.17:
		line(finish,a+bend,length,t/(step_time*1.17),size,k)
		return
	t-=step_time*1.17
	if t<rest:
		var dab:=smoothstep(.04,.40,t/rest)*(1.-smoothstep(.402,.978,t/rest))
		park(start-Vector2.from_angle(a)*k,a+bend,dab*(.37 if ground else .586))
		return
	turn(start,a+bend,-bend,(t-rest)/pivot_time,size,side,k)

func visit(anchor:Vector2,a:float,length:float,now:float,seed:float,size:float,side:float,depth:float):
	# A short advance, an antennal inspection, a few backward steps out
	# of the cell and a separate turn toward a neighbouring cell.
	var total:=5.44+2.18*(1.+cos(seed*.84))
	var u:=fposmod(now/total+seed*.7182,1.)
	var k:=BALANCE*size
	var start:=anchor-Vector2.from_angle(a)*length*.5
	if u<.142:line(start,a,length,u/.142,size,k)
	elif u<.496:
		var reach:=smoothstep(.149,.238,u)*(1.-smoothstep(.405,.491,u))
		var tap:=.898+.085*cos(seed+now*4.52)+.051*sin(7.31*now+seed*3.2)
		park(start+Vector2.from_angle(a)*(length+k),a,reach*depth*tap)
	elif u<.613:line(start+Vector2.from_angle(a)*length,a,-length,(u-.496)/.117,size,k)
	else:glance(start,a,(u-.613)/.387,size,side,.446*sin(17.757*seed),k)

func comb(anchor:Vector2,a:float,time:float,r:Array,side:int,offset:Vector2):
	var seed:float=r[3]
	var grade:float=r[7]
	var size:float=r[5]
	var distance:float=r[8]
	if distance>0. and absf(anchor.x)+absf(cos(a))*distance*.5<20.5:
		patrol(anchor,a,distance,time,seed*6.19,size,side,false)
	elif grade>.53 and not r[6]:
		visit(anchor,a,.176+.126*grade,time,seed*6.19,size,side,.723+.23*sin(seed))
	else:
		var cycle:=fposmod(time*(.103+.05*grade)+seed*.689,1.)
		glance(anchor,a,cycle,size,side,(.35+.197*cos(seed*8.46))*sin(seed*4.1),BALANCE*size)
		if phase<.0:stroke.w=.157*(.5+.5*cos(time*2.1+seed))
	if offset.length_squared()>.0003:
		# Give the lens room in an occupied passage. The closest bees
		# back away before the observer reaches the comb.
		var d:=offset.length()
		var alignment:=offset.angle()-theta
		var amount:=.543*sin(2.*alignment)*smoothstep(.011,.683,d)
		theta+=amount
		phase=fposmod(d*5.61*signf(cos(alignment)),2.)
		count=0
		stroke=Vector4(STRIDE,0.,0.,0.)
