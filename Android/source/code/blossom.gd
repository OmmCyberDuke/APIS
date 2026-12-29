extends RefCounted

const WATER=Vector3(-39.66,9.35,48.9)
const WATER_PLANE=Basis(Vector3(0.,0.,1.),Vector3.UP,Vector3(-1.,0.,0.))

# Same displacement field as shaders/breeze.gdshaderinc. The insect and
# camera stay on the flower during gusts. One world unit is a centimetre.
static func sway(p:Vector3,t:float)->Vector3:
	var h=clampf((p.y+27.65)*.025,0.,1.62)
	var wave=sin(.024*p.x+.037*p.z+t*1.77)+.71*sin(-.011*p.x+.053*p.z+t*1.06)
	return Vector3(.32+wave*.37,-.012*(wave+1.),.16*wave+.23*cos(t*1.57+p.x*.043))*h*h

static func plane(values:Array)->Basis:
	var normal=Vector3(values[5],values[6],values[7]).normalized()
	return Basis(Quaternion(Vector3.UP,normal))
