extends RefCounted

# Heights and offsets refer to the unbent, unscaled meshes in centimetres.
const SPECIES=["Terebélyes harangvirág","Réti szegfű","Közönséges orbáncfű","Hólyagos habszegfű"]
const LATIN=["Campanula patula","Dianthus deltoides","Hypericum perforatum","Silene vulgaris"]
const TIPS=[Vector3(0,35,0),Vector3(0,34,0),Vector3(0,37,0),Vector3(0,35,0)]
const EYES=[Vector3(3.54,5.32,6.9),Vector3(1.22,3.8,2.56),Vector3(2.35,3.76,3.57),Vector3(4.222,.29,3.35)]
const INFO=[
	"Az ibolyakék párta a tövén összenőtt. Öt hegyes cimpája kifelé hajlik.",
	"A fogazott szirmokon halvány pöttyök ülnek. A tövüknél húzódó bíborsávok együtt gyűrűt rajzolnak.",
	"Nézd meg a sárga szirmok szélét. Az apró sötét pontok mirigyek.",
	"A fehér virágnak öt, mélyen bevágott szirma van. Alattuk finom erek hálózzák be a felfújt csészét."
]

func create(geo,id:int,far:bool=false)->Node3D:
	assert(id>=0 and id<SPECIES.size())
	var plant=MeshInstance3D.new()
	plant.name=SPECIES[id]
	plant.mesh=geo.shape("wild14_"+str(id)+("far" if far else ""))
	plant.material_override=geo.material("wild14")
	plant.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	plant.extra_cull_margin=4.
	return plant
