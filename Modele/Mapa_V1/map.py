# Model w studach, układ Blendera X,Y,Z odpowiada X,-Z,Y w grze.
import bpy as b, math, random, json, os
from pathlib import Path
from mathutils import Vector as V,Matrix
from math import sin,cos,pi,radians as rad
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene;root=Path(__file__).parent.resolve()
rng=random.Random(144);R=rng.uniform;pick=rng.choice
P={'rock':'38404c','shelf':'636665','shade':'242438','blue':'344759','wall':'deb77e','plaster':'f5d399','oak':'714032','wood':'995239','board':'b7774c','beam':'412731','iron':'222337','brass':'d79b50','edge':'ffd990','roof':'20505b','tile':'32727a','red':'9e3836','scarlet':'de6842','moss':'59713e','grass':'87a747','fern':'adc553','leaf':'397659','deep':'1c5951','bark':'473039','vein':'704438','water':'2fabb3','foam':'bffff3','lamp':'ffac45','jade':'51fddd','cloth':'faddaa','dirt':'ad8457','violet':'8a609a'}
def linear(h):return [((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in [0,2,4]]
mats={}
for k,h in P.items():
 m=b.data.materials.new(k);m.use_nodes=True;col=(*linear(h),1);m.diffuse_color=col;bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs[0].default_value=col
 bs.inputs['Roughness'].default_value=.79
 if k in ['lamp','jade','foam']:
  bs.inputs['Emission Color'].default_value=col;bs.inputs['Emission Strength'].default_value={'lamp':3.5,'jade':2,'foam':.4}[k]
 mats[k]=m
groups={};group='Brink'
def geo(v,f,k):
 a,g,c=groups.setdefault(group,([],[],[]));n=len(a);a.extend(v);g.extend([tuple(n+i for i in q) for q in f]);c.extend([k]*len(f))
def box(p,s,k,ang=0,M=None):
 if M is None:M=Matrix.Rotation(ang,3,'Z')
 geo([V(p)+M@V((x*s[0]*.5,y*s[1]*.5,z*s[2]*.5)) for z in [-1,1] for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]],[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],k)
def line(a,d,w,k,h=None):
 a,d=V(a),V(d);q=d-a;box((a+d)/2,(w,h or w,q.length),k,M=q.to_track_quat('Z','Y').to_matrix())
def rod(a,d,r,t,k,n=8):
 a,d=V(a),V(d);M=(d-a).to_track_quat('Z','Y').to_matrix()
 v=[p+M@V((s*cos(2*pi*i/n),s*sin(2*pi*i/n),0)) for p,s in [(a,r),(d,max(.001,t))] for i in range(n)]
 geo(v,[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)],k)
def cyl(x,y,z,r,h,k,n=12,t=None):rod((x,y,z),(x,y,z+h),r,r if t is None else t,k,n)
def blob(p,s,k,n=7):
 v=[V(p)+V((s[0]*cos((i+j*.37)*2*pi/n)*rr,s[1]*sin((i+j*.37)*2*pi/n)*rr,s[2]*(z+R(-.12,.12)))) for j,(rr,z) in enumerate([(.54,-.74),(1,0),(.68,.6)]) for i in range(n)]
 v.extend([V(p)+V((0,0,s[2]*z)) for z in [-1,1]])
 f=[]
 for i in range(n):
  l=(i+1)%n;f.extend([(3*n,l,i),(3*n+1,i+2*n,l+2*n)])
  for j in [0,n]:f.extend([(i+j,l+j,i+j+n),(i+j+n,l+j,l+j+n)])
 geo(v,f,k)
def ring(p,r,w,k,vertical=False,n=24):
 def pt(i):
  a=2*pi*i/n
  return V(p)+V((cos(a)*r,0 if vertical else sin(a)*r,sin(a)*r if vertical else 0))
 for i in range(n):line(pt(i),pt(i+1),w,k)
def isle(x,y,z,r,top):
 cyl(x,y,z-55,r*.33,53,'rock',16,r*.98)
 cyl(x,y,z-3,r*.99,2.4,'shelf',20,r)
 cyl(x,y,z-.7,r,.7,top,24)
 for i in range(27):
  a=i*2*pi/27;u=x+cos(a)*r*.86;v=y+sin(a)*r*.86;h=R(18,64);s=R(.13,.22)*r
  rod((u*.76+x*.24,v*.76+y*.24,z-h),(u,v,z-R(1,5)),s*.38,s,pick(['rock','shade','blue']),6)
  if i%2==0:
   rod((u,v,z-6),(u,v,z-.8),s*.9,s*.91,top,7)
   for j in range(3):
    q=u+cos(a)*s*.92+j*.37;w=v+sin(a)*s*.92
    rod((q,w,z-2),(q+1,w,z-R(6,23)),.52,.07,'deep',5)
def tree(x,y,z,h,old=False):
 p=V((x,y,z));top=p+V((R(-.13,.13)*h,R(-.1,.1)*h,h*.76))
 rod(p,top,h*.116,h*.054,'bark',9)
 for j in range(6):
  a=j*pi/3;d=V((cos(a),sin(a),0));m=p.lerp(top,.57+R(-.1,.18));q=top+d*h*R(.12,.29)+V((0,0,R(-.13,.11)*h))
  rod(m,q,h*.05,h*.02,'vein',6);rod(p+V((0,0,h*.27)),p+d*h*.21,h*.068,.12,'bark',6)
  blob(q,(h*.247,h*.22,h*.152),pick(['leaf','deep','moss'] if old else ['leaf','moss','grass']))
 blob(top+V((0,0,h*.123)),(h*.32,h*.3,h*.19),'leaf' if old else 'grass')
def beacon(x,y,z):
 cyl(x,y,z,.24,4.7,'beam',6);cyl(x,y,z+4.5,.51,.28,'brass',6);cyl(x,y,z+4.78,.44,1.05,'lamp',6);cyl(x,y,z+5.83,.77,.56,'iron',6,.08)
def house(x,y,w,d,h,col,stucco):
 z=0;roof=h+w*.37
 box((x,y,h/2),(w,d,h),stucco)
 box((x,y,1),(w+.34,d+.34,2),'shelf')
 for i in [-1,1]:
  for j in [-1,1]:box((x+i*w/2,y+j*d/2,h/2),(.56,.56,h+.3),'beam')
 for a in range(0,int(h)+1,7):box((x,y,a+.17),(w+.66,d+.66,.48),'oak')
 for j in range(round(h/7)):
  Z=j*7+3.8
  for i in [-1,0,1]:
   X=x+i*w*.315;Y=y-d/2-.23
   if i==0 and j==0:
    box((X,Y,2.72),(3.8,.46,5.44),'beam');box((X,Y-.24,2.56),(3.15,.22,5),'wood')
    for s in [-1,1]:box((X+s*1.72,Y-.19,2.7),(.26,.35,5.4),'brass')
    continue
   for xx,yy,ww,dd in [(X,Y,2.35,.27),(x+w/2+.18,y+i*d*.31,.27,2.35)]:
    box((xx,yy,Z),(ww+.48,dd+.48,3.8),'beam');box((xx,yy,Z),(ww+.58 if ww<1 else ww,dd+.58 if dd<1 else dd,3.16),'lamp')
    box((xx,yy,Z),(ww+.68 if ww<1 else .17,dd+.68 if dd<1 else .17,3.23),'oak');box((xx,yy,Z),(ww+.69,dd+.69,.21),'oak')
  for sign in [-1,1]:
   X=x+sign*w*.17;box((X,y-d/2-.16,Z),(.32,.43,7),'oak')
 for s in [-1,1]:
  Y=y+s*d*.5
  geo([(x-w/2,Y,h),(x+w/2,Y,h),(x,Y,roof)],[(0,1,2) if s<0 else (2,1,0)],stucco)
  line((x,Y,h),(x,Y,roof),.47,'beam')
  for i in [-1,1]:line((x,Y,h),(x+i*w*.28,Y,h+w*.155),.31,'oak')
 for side in [-1,1]:
  a=side*math.atan(.74);M=Matrix.Rotation(a,3,'Y')
  for j in range(6):
   u=(w/2+1.6)*(j+.5)/6
   box((x+side*u,y,roof-.74*u+.38),((w/2+1.6)*1.25/6+.22,d+3,.65),col if j%2==0 else ('tile' if col=='roof' else 'scarlet'),M=M)
  for s in [-1,1]:line((x,y+s*(d/2+1.55),roof+.63),(x+side*(w/2+1.7),y+s*(d/2+1.55),h-.54),.62,'brass')
 box((x,y,roof+.66),(.85,d+4,.85),'beam')
 box((x+w*.29,y+2,roof-1),(2,2,7),'rock');box((x+w*.29,y+2,roof+2.6),(2.65,2.65,.7),'brass')
def bridge(start,end,name):
 global group
 group=name
 a,d=V(start),V(end);f=(d-a).normalized();r=f.cross(V((0,0,1))).normalized();up=r.cross(f);M=Matrix((r,f,up)).transposed()
 count=math.ceil((d-a).length/1.53)
 for j in range(count):
  p=a.lerp(d,(j+.5)/count)
  box(p-up*.27,(11.5,(d-a).length/count+.022,.54),pick(['wood','board','board','oak']),M=M)
 for s in [-1,1]:
  delta=r*s*5.25
  line(a+delta-up*.75,d+delta-up*.75,.95,'beam')
  for j in range(9):
   t=j/8;p=a.lerp(d,t)+delta
   box(p+V((0,0,1.27)),(.6,.6,3.74),'oak')
   box(p+V((0,0,3.1)),(.84,.84,.35),'brass')
   if j%4==0:cyl(*p[:2],p.z+3.31,.31,.7,'lamp',6)
   if j>0:
    for H in [1.35,2.78]:
     v=V((0,0,H));mid=prev.lerp(p,.5)+v-V((0,0,.37))
     line(prev+v,mid,.17,'beam');line(mid,p+v,.17,'beam')
   prev=p
  for j in range(4):
   p=a.lerp(d,j*.25)+delta;q=a.lerp(d,(j+1)*.25)+delta
   w=p.lerp(q,.5)-up*4
   line(p,w,.53,'oak');line(w,q,.53,'oak')
isle(-48,0,0,31,'dirt')
# Plac gildii
for i in range(-4,5):
 for j in range(-2,3):
  box((-40+i*4,j*3,-.08),(3.94,2.95,.22),pick(['shelf','shelf','rock']))
for r in [6.4,5.25,2]:ring((-42,0,.088),r,.114,'brass')
for i in range(8):
 a=pi*i/4
 line((-42+2*cos(a),2*sin(a),.1),(-42+5.25*cos(a),5.25*sin(a),.1),.115,'edge')
group='Guild'
house(-51,16,19,12,21,'roof','plaster')
house(-33,15,13,11,14,'red','wall')
house(-66,5,12,15,14,'roof','wall')
house(-60,-14,14,12,7,'red','plaster')
group='BellTower'
for h,r,t,k in [(0,5,5,'rock'),(17,5.6,5.6,'brass'),(18,4.6,4.2,'wall'),(26,5.3,5.3,'oak'),(27,4.5,4.5,'roof'),(34,6.6,.38,'roof')]:
 cyl(-22,8,h,r,{0:17,17:1,18:8,26:1,27:7,34:11}[h],k,8,t)
for i in range(8):
 a=i*pi/4
 cyl(-22+cos(a)*4.46,8+sin(a)*4.46,18,.27,16,'beam',6)
 cyl(-22+cos(a)*4.01,8+sin(a)*4.01,28,.69,4.2,'lamp',6)
cyl(-22,8,44,.16,6,'brass');box((-19.4,8,48),(5,.21,2.1),'red')
ring((-22,3.54,21.8),3,.46,'brass',True,16)
for a in [1.32,3.65]:line((-22,3.25,21.8),(-22+cos(a)*2.3,3.25,21.8+sin(a)*2.3),.25,'beam')
group='Market'
for x,y in [(-43,-14),(-30,-12),(-66,-6)]:
 for i in [-1,1]:
  for j in [-1,1]:cyl(x+i*4.4,y+j*2.7,0,.19,7.5,'beam',6)
 box((x,y+1.9,1.34),(9,2,2.68),'oak')
 for j in range(7):
  k='red' if j%2==0 else 'cloth'
  box((x+(j-3)*1.48,y,7.55),(1.49,7,.35),k,M=Matrix.Rotation(-.19,3,'X'))
  box((x+(j-3)*1.48,y+3.45,6.37),(1.49,.18,1.1),k)
  cyl(x+(j-3)*1.1,y+1.8,2.7,.37,R(.42,1.38),pick(['jade','brass','iron']),6)
for x,y in [(-52,6),(-25,-6),(-23,6),(-57,-6),(-34,6)]:beacon(x,y,0)
group='Quay'
for i in range(24):
 a=pi+.15+i*.118
 x,y=-48+29.7*cos(a),29.7*sin(a)
 cyl(x,y,0,.32,3.55,'oak',6)
 cyl(x,y,3.5,.4,.3,'brass',6)
 if i%4==0:cyl(x,y,3.8,.29,.88,'lamp',6)
 if i:
  for h in [1.4,2.9]:line((X,Y,h),(x,y,h),.23,'beam')
 X,Y=x,y
for x in [-56,-46]:
 box((x,9.3,12),(2.6,.24,7),'red')
 for s in [-1,1]:
  for t in [-1,1]:line((x,9.12,12+t*1.72),(x+s*.92,9.12,12),.17,'brass')
for x,y in [(-31,-7),(-34,-7),(-38,6),(-59,-6),(-47,-8)]:
 box((x,y,1.21),(2.6,2.5,2.42),'wood')
 for z in [.26,2.21]:box((x,y,z),(2.73,2.65,.24),'iron')
 line((x-1.2,y+1.3,.27),(x+1.2,y+1.3,2.17),.25,'oak')
group='WeighStation'
isle(45,0,-18,12,'shelf')
for r in [7.6,6.6,3]:ring((45,0,-17.88),r,.2,'brass')
for i in range(4):
 a=i*pi/2
 line((45+6.6*cos(a),6.6*sin(a),-17.86),(45+6.6*cos(a+pi/2),6.6*sin(a+pi/2),-17.86),.14,'jade')
 cyl(45+7*cos(a),7*sin(a),-17.8,.55,.09,'brass',6)
for x in [36,54]:
 cyl(x,5,-18,1.4,24,'iron',8,1)
 for z in [-17,-14,-2,4,6]:cyl(x,5,z,1.64,.7,'brass',8)
 line((x,5,-2),(45,5,7),.76,'oak')
box((45,5,6),(26,2,1.9),'beam');box((45,5,6.92),(26,2.1,.35),'brass')
for r in [5,4.25,2.32]:ring((45,3,6),r,.51,'brass' if r!=2.32 else 'jade',True)
for i in range(12):
 a=i*pi/6
 line((45+2.32*cos(a),3,6+2.32*sin(a)),(45+5.7*cos(a),3,6+5.7*sin(a)),.3,'brass')
for x,z in [(33,-9),(57,-5)]:
 for s in [-1,1]:line((x,5,6),(x+s*2.55,5,z),.14,'iron')
 cyl(x,5,z-1.6,1.32,1.6,'brass',10,3);cyl(x,5,z,2.48,.3,'jade',10)
 for j in [-1,0,1]:rod((x+j,5,z),(x+j*1.6,5,z+R(2,5)),.81,.02,'jade',5)
for x in [38,52]:beacon(x,-6,-18)
bridge((-18,0,0),(34,0,-18),'WestBridge')
bridge((45,-11,-18),(45,-57,-36),'GroveBridge')
group='Brightgrove'
isle(45,-82,-36,26,'grass')
for i in range(9):box((45+.8*sin(i),-58-i*3,-36.15),(8.2,3.1,.42),'dirt')
for x,y,h in [(32,-68,23),(24,-80,31),(27,-92,18),(48,-101,9),(55,-65,28),(66,-76,24),(62,-97,13)]:tree(x,y,-36,h)
for i in range(86):
 a=R(0,2*pi);r=R(14,24);x=45+r*cos(a);y=-82+r*sin(a)
 if abs(x-45)<6 or abs(x-60)<4:continue
 for j in range(3):rod((x+j*.4,y,-36),(x+j*.55+R(-.7,.7),y+.32,-36+R(.45,2)),.36,.015,pick(['fern','leaf','moss']),4)
group='Spring'
for j in range(6):
 p=(59+R(-2,2),-69+R(-2,3),-34)
 blob(p,(4,4,R(4,8)),'rock')
for i in range(4):
 x=58+i*1.24
 rod((x,-69,-29.4),(x,-74,-35.62),.59,.88,'foam' if i==0 else 'water',6)
 box((x,-88,-35.77),(1.28,29,.28),'water')
 rod((x,-102,-35.85),(x+R(-2,2),-106,-109),.77,.32,'foam' if i==2 else 'water',6)
for i in range(21):blob((R(57,62),R(-76,-73),-35.43),(.49,.65,R(.22,.74)),'foam',5)
group='Camp'
for i in range(10):
 a=i*pi/5;blob((39+cos(a)*2.2,-83+sin(a)*2.2,-35.61),(.79,.66,.68),'shelf',5)
for i in range(5):rod((39+cos(i),-83+sin(i),-35.9),(39+.4*cos(i),-83+.4*sin(i),R(-34,-32)),.7,.01,'lamp',5)
for x,y in [(33,-89),(50,-92)]:
 for s in [-1,1]:
  box((x+s*2.45,y,-32.95),(.33,10,7.95),'cloth' if x==33 else 'red',M=Matrix.Rotation(-s*.676,3,'Y'))
  for j in [5,-5]:line((x+s*5,y+j,-36),(x,y+j,-29.4),.29,'oak')
 box((x,y,-29.6),(.4,12,.44),'beam')
for x,y in [(39,-62),(51,-62),(34,-81),(50,-84)]:beacon(x,y,-36)
# Korzenie schodzące w głąb
group='Understory'
for x,y,z,d in [(-46,0,-10,1),(45,0,-28,-1),(44,-84,-47,-1)]:
 for i in range(7):
  p=V((x,y,z));u=R(-1,1);length=R(23,67)
  for j in range(5):
   q=p+V((d*length*(.31-.063*j),u*12,-3-j*3+R(-3,3)))
   rod(p,q,5-j,4.2-j,'bark' if i%2 else 'vein',7);p=q
group='DistantRim'
for i in range(21):
 a=-.42+i*.18;x=12+cos(a)*R(106,122);y=-19+sin(a)*R(112,132);z=R(-40,16)
 if x>74 and y<-29:continue
 r=R(14,24)
 rod((x,y,-146),(x,y,z),r*.63,r,pick(['blue','rock','shade']),8)
 cyl(x,y,z,r,1.8,'moss',8)
 if i%2:tree(x,y,z,R(42,84),True)
 for j in range(4):rod((x,y,z),(x*.57+R(-10,10),y*.62,z-40-j*9),4,.08,'bark',6)
for x,y,z,h in [(-74,23,0,51),(-82,-19,-7,44),(42,43,-17,58),(8,62,-4,52)]:
 rod((x,y,-143),(x,y,z),11,15,'rock');tree(x,y,z,h,True)
group='Depth'
cyl(0,0,-154,700,2,'deep',32)
for j in range(35):
 x,y=R(-82,100),R(-114,89)
 rod((x,y,-151),(x,y,R(-129,-88)),7,.32,'blue',6)

group='FarCliffs'
for i in range(32):
 a=i*pi/16
 x=182*cos(a);y=173*sin(a)-22
 if y<-85 and x>-55:continue
 rod((x,y,-155),(x,y,R(-17,58)),29,28,pick(['shade','blue','rock']),7)
for i in range(8):
 x=-27+i*14;y=-152-R(0,20)
 rod((x,y,-154),(x,y,R(-50,-23)),16,12,'blue',7)
group='CampSupplies'
for x,y in [(35,-85),(37,-86),(43,-88),(44,-90),(42,-92),(34,-78)]:
 cyl(x,y,-36,1,2.38,'wood',9)
 for z in [-35.74,-34.06]:cyl(x,y,z,1.05,.21,'iron',9)
for i in range(32):
 x=R(29,55);y=R(-101,-95)
 if (x-45)**2+(y+82)**2>24**2:continue
 for j in range(5):rod((x,y,-36),(x+R(-1,1),y+R(-1,1),R(-35.3,-33.5)),.47,.02,pick(['fern','leaf','moss']),4)
# Skala sceny 1 jednostka = 0,28 metra.
sc.unit_settings.system='METRIC';sc.unit_settings.scale_length=.28
objects={}
for name,(verts,faces,colors) in groups.items():
 mesh=b.data.meshes.new(name);mesh.from_pydata(verts,[],faces);assert not mesh.validate()
 ks=list(dict.fromkeys(colors))
 for k in ks:mesh.materials.append(mats[k])
 for p,k in zip(mesh.polygons,colors):p.material_index=ks.index(k)
 o=b.data.objects.new(name,mesh);sc.collection.objects.link(o);objects[name]=o
 mesh.calc_loop_triangles();print(name,len(mesh.loop_triangles))
b.context.view_layer.update()
path=[(-55,0,0),(-18,0,0),(34,0,-18),(45,0,-18),(45,-11,-18),(45,-57,-36),(45,-83,-36)]
dg=b.context.evaluated_depsgraph_get()
errors=[];count=0
for start,end in zip(path,path[1:]):
 a,d=V(start),V(end);r=(d-a).cross(V((0,0,1))).normalized();steps=math.ceil((d-a).length*2)
 for j in range(steps+1):
  for i in [-2,0,2]:
   p=a.lerp(d,j/steps)+r*i
   hit,pt,_,_,o,_=sc.ray_cast(dg,p+V((0,0,6)),(0,0,-1),distance=7)
   count+=1
   if not hit or abs(pt.z-p.z)>.45:errors.append((list(p),o.name if hit else 'gap',pt.z))
print('ROUTE',count,len(errors),errors[:4]);assert not errors
(root/'Route.json').write_text(json.dumps({'studMeters':.28,'xyzStuds':[[x,z,-y] for x,y,z in path],'samples':count,'issues':errors},indent=2))
# Plik wymiany w metrach, lokalna scena Blendera w studach.
for o in objects.values():o.scale=(.28,)*3
b.ops.export_scene.gltf(filepath=str(root/'Brink.glb'),export_format='GLB',export_apply=True,export_yup=True)
for o in objects.values():o.scale=(1,1,1)
def aim(o,p):o.rotation_euler=(V(p)-o.location).to_track_quat('-Z','Y').to_euler()
for xyz,power,c in [((-80,-48,118),3.65,(1,.81,.6)),((35,55,33),1.85,(.45,.87,1))]:
 b.ops.object.light_add(type='SUN',location=xyz);o=b.context.object;o.data.energy=power;o.data.angle=.13;o.data.color=c;aim(o,(0,0,0))
for p,k,power in [((39,-83,-32),(1,.31,.06),800),((0,-24,-74),(.04,1,.84),155000),((45,0,-11),(.07,1,.82),780),((-36,-4,8),(1,.5,.16),1600)]:
 b.ops.object.light_add(type='POINT',location=p);o=b.context.object;o.data.energy=power;o.data.color=k;o.data.shadow_soft_size=4
sc.world=b.data.worlds.new('Morning');sc.world.color=(.32,.42,.55)
# Lekka mgła zatrzymana w obrębie kotliny.
b.ops.mesh.primitive_cube_add(size=2,location=(0,0,-43));mist=b.context.object;mist.name='Mist_preview';mist.scale=(168,167,134);mist.display_type='WIRE'
m=b.data.materials.new('Mist');m.use_nodes=True;nt=m.node_tree;nt.nodes.clear();out=nt.nodes.new('ShaderNodeOutputMaterial');fog=nt.nodes.new('ShaderNodeVolumeScatter');fog.inputs['Density'].default_value=.0011;fog.inputs['Color'].default_value=(.32,.65,.82,1);nt.links.new(fog.outputs[0],out.inputs['Volume']);mist.data.materials.append(m)
sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.use_denoising=True;sc.cycles.max_bounces=3;sc.cycles.volume_bounces=1
sc.render.resolution_x=1440;sc.render.resolution_y=900;sc.render.resolution_percentage=100
sc.view_settings.look='AgX - Medium High Contrast'
cams=[]
for name,loc,at,lens in [('Panorama',(98,-273,164),(0,-39,-12),36),('Road',(4,0,-1),(44,0,-16),24),('GuildSquare',(-26,-3,6),(-49,12,10),19),('Grove',(47,-69,-30),(40,-88,-34),22),('Balance',(43,-24,-8),(45,4,-3),22),('Plan',(0,-27,245),(0,-27,-20),0)]:
 b.ops.object.camera_add(location=loc);cam=b.context.object;cam.name=name;aim(cam,at);cams.append(cam)
 if lens:cam.data.lens=lens
 else:cam.data.type='ORTHO';cam.data.ortho_scale=288
sc.camera=cams[0]
for a in b.context.screen.areas:
 if a.type=='VIEW_3D':a.spaces.active.region_3d.view_perspective='CAMERA';a.spaces.active.overlay.show_overlays=False;a.spaces.active.shading.color_type='MATERIAL'
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(root/'Brink.blend'))
for cam in cams:
 sc.camera=cam;mist.hide_render=cam.name=='Plan'
 sc.render.filepath=str(root/(cam.name+'.png'));b.ops.render.render(write_still=True)
