from fit import *
def contact(vertices):
 # Klasyczna skrzynka Torso, bez założenia o siatce Female.
 d=np.abs(vertices)-[1,1,.5]
 return float(np.min(np.max(d,axis=1)))
result={}
for f in sorted((models/'Przymiarki_R6/GLB').glob('*/*Neck*.glb')):
 v=points(f)+[0,1,0]
 result[f.stem]=round(contact(v),4)
assert len(result)==9
print(result)
(root/'Torso.json').write_text(json.dumps(result,indent=2))
