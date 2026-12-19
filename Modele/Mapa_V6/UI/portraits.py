import bpy as b, math
from mathutils import Vector
from pathlib import Path
out=Path(__file__).parent
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
sc.render.engine='CYCLES';sc.cycles.samples=5;sc.cycles.use_denoising=True;sc.cycles.max_bounces=2
sc.render.resolution_x=540;sc.render.resolution_y=720;sc.render.resolution_percentage=100
sc.render.film_transparent=True;sc.render.image_settings.color_mode='RGBA'
sc.view_settings.look='AgX - Medium High Contrast'
def aim(o):o.rotation_euler=(Vector((0,0,3))-o.location).to_track_quat('-Z','Y').to_euler()
b.ops.object.camera_add(location=(-5,-17,5.1));sc.camera=b.context.object;aim(sc.camera)
sc.camera.data.type='ORTHO';sc.camera.data.ortho_scale=7.6
for pos,c,p in [((-4,-5,9),(1,.74,.5),820),((3,-5,4),(.37,.69,.88),330),((2,2,7),(.42,.85,1),1500)]:
 b.ops.object.light_add(type='AREA',location=pos);o=b.context.object;o.data.energy=p;o.data.size=4;o.data.color=c;aim(o)
def mat(h):
 m=b.data.materials.new(h);m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs[0].default_value=(*( (x/255)**2.2 for x in bytes.fromhex(h)),1);bs.inputs['Roughness'].default_value=.84
 return m
def cube(x,y,z,w,d,h,k,a=0,r=.015):
 b.ops.mesh.primitive_cube_add(size=1,location=(x,y,z));o=b.context.object;o.dimensions=(w,d,h)
 b.ops.object.transform_apply(location=False,rotation=False,scale=True)
 o.rotation_euler.y=a;o.data.materials.append(k)
 if r:
  mod=o.modifiers.new('Edge','BEVEL');mod.width=r;mod.segments=1
 return o
def tint(m,h):
 m.node_tree.nodes.get('Principled BSDF').inputs[0].default_value=(*((x/255)**2.2 for x in bytes.fromhex(h)),1)
ink=mat('15151e');hide=mat('472d29');gold=mat('bc9058');iron=mat('404352');linen=mat('ded1ae')
skin=mat('ac7856');coat=mat('23313b');accent=mat('804338');fur=mat('3a292c');eye=mat('ffcf68')
cube(0,0,4.52,1.24,1.2,1.16,skin,r=.13)
cube(0,0,3,2,1,2,coat)
for s in [-1,1]:
 x=s*1.53
 cube(x,0,3.21,1,1,1.65,coat,s*-.045)
 cube(x,0,2.25,.93,.91,.6,skin,r=.06)
 cube(x,0,3.77,1.09,1.07,.52,iron,-s*.09,.07)
 for z in [3.58,2.6,2.88]:cube(x,0,z,1.056,1.06,.062,gold)
 cube(x,0,2.72,1.05,1.04,.43,hide)
 cube(s*.506,0,1.06,.99,1,2.03,ink)
 cube(s*.506,-.05,.48,1,1.14,.91,hide,r=.05)
 for z in [.1,.91,1.03]:cube(s*.506,-.055,z,1.023,1.17,.094,ink)
 cube(s*.506,-.59,.79,.92,.07,.092,gold)
 cube(s*.24,-.609,4.49,.278,.032,.113,ink,0,0)
 cube(s*.211,-.629,4.48,.093,.02,.094,eye,0,0)
 cube(s*.26,-.611,4.61,.3,.04,.05,fur,-s*.18,0)
 cube(s*.31,-.604,4.31,.16,.022,.035,accent,s*.27,0)
cube(0,-.606,4.16,.22,.022,.031,ink)
cube(0,0,3.96,2.17,1.28,.34,accent,r=.08)
cube(-.1,-.66,3.8,1.84,.14,.29,accent,-.14)
cube(.53,-.675,3.46,.34,.11,.84,accent,-.13)
cube(-.04,-.55,3.07,.18,.09,2.27,hide,.79)
for z in [2.67,2.9,3.13]:cube(.07,-.633,z,.08,.04,.08,gold,.78)
cube(0,0,2.28,2.07,1.16,.26,hide)
cube(0,-.61,2.28,.37,.13,.33,gold)
cube(0,-.69,2.28,.22,.05,.18,ink)
cube(-.8,-.62,2.16,.57,.37,.54,hide,r=.06)
cube(-.8,-.83,2.22,.55,.09,.19,accent)
cube(-.8,-.9,2.21,.087,.05,.085,gold)
# Strój zwiadowcy, klamra z turkusem i osobne płyty karwaszy
jade=mat('4bdcc4');brass=mat('876145');leather=mat('36242b')
for s in [-1,1]:
 for j in range(3):
  cube(s*1.55,0,3.54+j*.185,1.12-.065*j,1.14,.245,leather if j!=1 else hide,-s*.13,.035)
  cube(s*1.55,-.58,3.51+j*.185,1.12-.065*j,.05,.035,brass,-s*.13)
  cube(s*1.55,-.56,2.52+j*.132,.8,.075,.105,iron,s*.08)
  cube(s*.72,-.56,1.76-j*.27,.54,.15,.31,coat,s*.1)
 for z in [2.67,3.62]:
  cube(s*1.56,-.63,z,.09,.04,.09,gold,.78)
 cube(s*.51,-.59,.18,.98,.12,.24,iron,r=.04)
 cube(s*.51,-.563,1.31,.74,.15,.48,leather,r=.05)
 cube(s*.51,-.65,1.31,.47,.06,.085,brass)
 cube(s*.66,-.67,3.1,.07,.07,1.2,brass,s*.14)
 cube(s*1.48,-.51,2.17,1.01,.14,.42,leather)
 cube(s*1.48,-.55,2.29,1.03,.15,.07,brass)
cube(.53,-.78,3.77,.35,.095,.35,gold,.785)
cube(.53,-.85,3.77,.255,.08,.255,ink,.785)
cube(.53,-.91,3.77,.124,.05,.18,jade,.785)
cube(.73,-.64,2.23,.42,.26,.56,leather,r=.05)
cube(.73,-.8,2.28,.44,.08,.2,hide)
cube(.73,-.85,2.28,.076,.05,.085,gold)
cube(-.1,-.715,3.95,1.85,.16,.19,accent,.085)
cube(-.24,-.718,3.76,1.37,.13,.11,accent,-.14)
cube(-.34,.66,2.5,2.28,.25,3.44,coat,-.12)
ears=[];fins=[]
for s in [-1,1]:
 for j in range(5):
  ears.append(cube(s*(.64+j*.055),-.09,5.08+j*.166,.51-j*.094,.24,.21,fur,-s*.18))
  fins.append(cube(s*(.73+j*.072),.03,4.52+j*.092,.18,.17,.72-j*.083,accent,s*.46))
ears.append(cube(0,-.635,4.28,.12,.04,.075,fur))
hair=[]
for style in ['Messy','Bob','Spiky']:
 b.ops.import_scene.gltf(filepath=str(out.parents[2]/'assets'/'hair'/('hair_'+style+'.glb')))
 objs=list(b.context.selected_objects)
 for o in objs:
  o.location.z+=4.62;o.scale=(1.12,1.12,1.07)
  b.context.view_layer.update()
  for vert in o.data.vertices:
   p=o.matrix_world@vert.co
   if p.y<-.31 and abs(p.x)<.61 and p.z<4.96:
    p.z=4.96-(4.96-p.z)*.36
    vert.co=o.matrix_world.inverted()@p
  o.data.materials.clear();o.data.materials.append(fur)
 hair.append(objs)
for race in range(3):
 for o in ears:o.hide_render=race!=1
 for o in fins:o.hide_render=race!=2
 tint(coat,['273443','443238','203c41'][race])
 for variant in range(4):
  tint(fur,[['30222a','693f32','a27342','dedad8'],['583637','764637','e1ded1','211c34'],['252233','334750','acb7bd','194048']][race][variant])
  tint(skin,['ac795b','99654a','7c929d'][race] if variant!=2 or race==0 else 'dfcbb1')
  tint(accent,['8a3c2a','245551','704284','7f342a'][variant] if race!=2 else ['395362','488596','99c9c4','56d8bd'][variant])
  tint(eye,['ffbe74','8affdf','ff5555','79ffff'][variant])
  for i,objs in enumerate(hair):
   for j,parts in enumerate(hair):
    for o in parts:o.hide_render=i!=j
   sc.render.filepath=str(out/f'R{race}{variant}{i}.png');b.ops.render.render(write_still=True)