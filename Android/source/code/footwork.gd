extends RefCounted

# A step is one exchange of the two tripods. On a stop, both sets gather
# before the head dips. At each contact sample the *planted* pose, never
# the changing torso position. The result is independent of frame rate.
const HALF_STEP:=.166
const WIDTH:=37
const COUNT:=54
const GRID:=40
const SUB:=120.
const CELLS:=44*GRID
const SIZE:=99*GRID*CELLS*3
const FORE:=[Vector3(.152,.235,.095),Vector3(.203,.156,.135),Vector3(.253,.202,.226),Vector3(.30,.068,.25),Vector3(.38,.023,.274),Vector3(.483,.009,.278)]
const MIDDLE:=[Vector3(.033,.221,.095),Vector3(-.008,.158,.147),Vector3(.053,.23,.27),Vector3(-.051,.077,.326),Vector3(-.088,.024,.357),Vector3(-.037,.008,.438)]
const REAR:=[Vector3(-.107,.244,.079),Vector3(-.144,.171,.153),Vector3(-.114,.227,.232),Vector3(-.326,.115,.282),Vector3(-.429,.043,.298),Vector3(-.553,.01,.309)]
const BASKET:=[Vector3(-.107,.244,.079),Vector3(-.144,.171,.153),Vector3(-.081,.373,.297),Vector3(-.296,.151,.353),Vector3(-.466,.043,.363),Vector3(-.59,.01,.374)]
var original:=[PackedVector3Array(),PackedVector3Array()]
var lengths:=[PackedFloat32Array(),PackedFloat32Array()]
var points:=PackedVector3Array()
var poses:=Image.create(WIDTH,COUNT+2,false,Image.FORMAT_RGBAF)
var texture:ImageTexture
var used:=2
var field:=PackedByteArray()
var east:=0
var west:=0
var crown_e:=0
var crown_w:=0
var axis:=0.

func setup(body):
	field=FileAccess.get_file_as_bytes("res://geo/rims.bin").decompress(SIZE,FileAccess.COMPRESSION_DEFLATE)
	assert(field.size()==SIZE,"Wax contact field")
	points.resize(6)
	for species in 2:
		var list:=PackedVector3Array()
		var links:=PackedFloat32Array()
		for foot in 6:
			var leg=FORE if foot<2 else (MIDDLE if foot<4 else (BASKET if species==0 else REAR))
			var sign_z:=1. if foot%2==0 else -1.
			for j in 6:
				var p:Vector3=leg[j]*Vector3(1.,1.,sign_z)
				links.append(0. if j==0 else list[-1].distance_to(p))
				list.append(p)
				poses.set_pixel(6*foot+j,species,Color(p.x,p.y,p.z))
		original[species]=list
		lengths[species]=links
	texture=ImageTexture.create_from_image(poses)
	body.set_shader_parameter("tarsal_pose",texture)

func reset(comb):
	used=2
	if comb and comb.active:
		axis=comb.gap_x
		east=lower(comb.gap)
		west=lower(comb.gap+1)
		crown_e=upper(comb.gap)
		crown_w=upper(comb.gap+1)

func lower(i:int)->int:
	return (46 if i in [0,1,8,9] else (23 if i in [2,7] else 0))*GRID

func upper(i:int)->int:
	return (69 if i in [1,3,4,5,8] else 84)*GRID

func publish():
	if used>2:texture.update(poses)

func on_wax(y:float,z:float,s:float)->Vector3:
	# Positive and negative faces of a frame are mirror-mounted. z is
	# mirrored by the caller. The map only includes solid caps and rims.
	var top:=y>25.5
	var offset:float=27. if top else 2.
	var layer:int=(crown_e if s>0. else crown_w) if top else (east if s>0. else west)
	var iy:=clampi(roundi((y-offset)*GRID),0,(15 if top else 23)*GRID-1)
	var iz:=clampi(roundi((z+22.)*GRID),0,CELLS-1)
	var k:=3*((iy+layer)*CELLS+iz)
	return Vector3(axis+s*(1.07+float(field[k])/700.-1.75),
		offset+float(iy)/GRID+float(field[k+1]-128)/SUB,
		s*(float(iz)/GRID-22.+float(field[k+2]-128)/SUB))

func cost(t:Vector3,p:Vector3,hip:Vector3,reach:float)->float:
	var e:=Vector2(t.y-p.y,t.z-p.z)
	var excess:=maxf(.0,t.distance_to(hip)-reach)
	return e.length_squared()+23.*excess*excess

func anchor(p:Vector3,hip:Vector3,s:float,local:Vector3,size:float)->Vector3:
	var t:=on_wax(p.y,s*p.z,s)
	var h:=Vector2(hip.y-p.y,hip.z-p.z)
	# Judge reach at the *same* mid-stance position throughout contact.
	# Leave spare length for movement to either side of that midpoint.
	var z:=s*hip.z
	var y:=hip.y
	var rise:=1.241+.020*sin(1.334*y+z*.51)+.022*cos(z*1.04-.67*y)+.018*sin(3.02*y-1.72*z)
	rise+=.034*(1.-smoothstep(.72,1.08,Vector2((y-11.)/8.2,z/15.1).length()))+.021*smoothstep(34.15,37.71,y)
	hip.x=axis+s*(rise+.035+(local.y-.009)*size-1.75)
	var reach:float=(.435 if local.x>.1 else (.468 if local.x>0. else .576))*size
	if t.distance_squared_to(hip)<=reach*reach:return t
	var v:=h.normalized()
	var best:=cost(t,p,hip,reach)
	var first:=t
	for k in 6:
		var step:=v*(.112 if k<=2 else .214)
		if k%3!=0:step+=v.orthogonal()*(.104 if k%3==1 else -.104)
		var other:=on_wax(p.y+step.x,(p.z+step.y)*s,s)
		if other==first:continue
		var candidate:=cost(other,p,hip,reach)
		if candidate<best:
			t=other
			best=candidate
			if best<.0022:break
	return t

# The nominal toe and hip move together to the stance midpoint. During
# a pivot, keep the centre of mass on its side of the supporting tripod.
func hold(xf:Transform3D,inv:Transform3D,toe:Vector3,hip:Vector3,side:float,ds:float,m:Vector4)->Vector3:
	var root:=hip
	if absf(m.y)>.00001:
		var a:=ds*m.y
		var c:=cos(a)
		var b:=sin(a)
		var r:=m.x/m.y
		var x:=toe.x+m.z
		var z:=toe.z-r
		toe.x=x*c-z*b-m.z
		toe.z=x*b+z*c+r
		x=hip.x+m.z
		z=hip.z-r
		hip.x=x*c-z*b-m.z
		hip.z=x*b+z*c+r
	else:
		toe.x+=ds*m.x
		hip.x+=ds*m.x
	var aim:=xf*toe
	if side==0.:
		aim.y=0.
	else:aim=anchor(aim,xf*hip,side,root,xf.basis.y.length())
	var local:=inv*aim
	local.y+=toe.y
	return local

func solve(row:int,k:int,rest:PackedVector3Array,links:PackedFloat32Array,goal:Vector3):
	# A short backward-forward solve keeps the cuticle and its hairs
	# attached across all five links, including the pollen basket.
	var error:=goal-rest[k+5]
	points[0]=rest[k]
	for j in range(1,5):
		points[j]=rest[k+j]+error*(float(j*j)*.04)
	points[5]=goal
	for iteration in 6:
		for j in range(4,0,-1):
			points[j]=points[j+1]+(points[j]-points[j+1]).normalized()*links[k+j+1]
		for j in range(1,5):
			points[j]=points[j-1]+(points[j]-points[j-1]).normalized()*links[k+j]
		if absf(points[4].distance_to(goal)-links[k+5])<.00087:break
	# Distribute a small residual along the leg, never across a joint gap.
	var end:=points[4]+(goal-points[4]).normalized()*links[k+5]
	var extra:=goal-end
	var span:=links[k+1]+links[k+2]+links[k+3]+links[k+4]+links[k+5]
	var distance:=.0
	for j in 6:
		distance+=links[k+j]
		var q:=points[j]+(extra*(distance/span) if j<5 else Vector3.ZERO)
		poses.set_pixel(k+j,row,Color(q.x,q.y,q.z))

func bind(xf:Transform3D,data:Color,caste:String,m:Vector4,count:int,blend:float)->Color:
	if blend<.001 or used>=COUNT+2 or data.b>.99 or (int(data.a)&242)!=0:return data
	var species:=0 if caste=="worker" else 1
	var rest:PackedVector3Array=original[species]
	var links:PackedFloat32Array=lengths[species]
	var side:=signf(xf.basis.y.x) if absf(xf.basis.y.x)>.65 else .0
	var inv:=xf.affine_inverse()
	var q:=maxf(0.,data.g)
	var segment:=floori(q)
	var u:=smoothstep(.078,.922,q-segment)
	var body:=q-.5
	var prev:=float(segment-1)
	var same:=float(segment)
	var next:=float(segment+1)
	if count>0:
		prev=clampf(prev,0.,count)
		same=clampf(same,0.,count)
		next=clampf(next,0.,count)
		body=clampf(body,0.,count)
	if count==-1 or data.g<0.:
		body=0.
		prev=0.
		same=0.
		next=0.
	for foot in 6:
		var k:=foot*6
		var changing:=((foot+int(foot in [2,3])+segment)&1)==0 and next>prev
		var a:=hold(xf,inv,rest[k+5],rest[k],side,(prev if changing else same)-body,m)
		if changing:
			var b:=hold(xf,inv,rest[k+5],rest[k],side,next-body,m)
			a=a.lerp(b,u)
			var up:=(.068 if foot<2 else .057)*4.*u*(1.-u)
			a.y+=up
			a.z+=signf(rest[k+5].z)*.217*up
		solve(used,k,rest,links,a)
	poses.set_pixel(36,used,Color(float(species),data.g,m.w,blend*(1.-smoothstep(.15,.865,data.b))))
	# Every row up to 1079 is exactly representable in a GLES instance.
	data.g=1024.+used
	used+=1
	return data
