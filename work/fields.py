# Continuous anatomical fields avoid pulling disconnected folds and texture-island seams apart.
x,y,z=v.T;ab=np.abs(x)
def ease(a,b,p):
 f=np.clip((p-a)/(b-a),0,1);return f*f*(3-2*f)
def interp(z,zz,xx):return np.interp(z,zz,xx)
W={}
head=ease(.747,.795,z)
hairmask=(ease(.005,.078,y)*ease(.265,.39,z)*(1-ease(.81,.91,z)))
sleeve=ease(.315,.39,z)*(1-ease(.692,.742,z))*ease(interp(z,[.32,.40,.47,.55,.63,.70],[.168,.143,.135,.096,.079,.064])-.012,interp(z,[.32,.40,.47,.55,.63,.70],[.168,.143,.135,.096,.079,.064])+.012,ab)*(1-ease(-.003,.075,y))
remaining=1-head
W['Head']=head;W['Hair']=remaining*hairmask;remaining=remaining*(1-hairmask)
sleeveweight=remaining*sleeve;remaining=remaining*(1-sleeve)
for sg,side in [(1,'.L'),(-1,'.R')]:
 sw=sleeveweight*(x*sg>0)
 lower=1-ease(.524,.59,z);hand=(1-ease(.448,.481,z))*ease(.07,.12,-y)
 W['Hand'+side]=sw*lower*hand;W['Forearm'+side]=sw*lower*(1-hand);W['Arm'+side]=sw*(1-lower)
shoe=(1-ease(.06,.099,z))*(1-ease(.034,.081,abs(ab-.064)))*(1-ease(.045,.095,y))
dress=1-ease(.43,.569,z)
for sg,side in [(1,'.L'),(-1,'.R')]:
 ss=ease(-.082,.082,x*sg);W['Skirt'+side]=remaining*dress*(1-shoe)*ss
 W['Foot'+side]=remaining*dress*shoe*ease(-.014,.014,x*sg)
remaining=remaining*(1-dress)
chest=ease(.603,.684,z);neck=ease(.711,.753,z);sp=ease(.52,.608,z)
W['Neck']=remaining*neck;W['Chest']=remaining*(1-neck)*chest;W['Spine']=remaining*(1-neck)*(1-chest)*sp;W['Pelvis']=remaining*(1-neck)*(1-chest)*(1-sp)
for n in names:
 g=body.vertex_groups.new(name=n)
 if n not in W:continue
 quant=np.round(W[n]*255).astype(np.uint8);ids=np.flatnonzero(quant);order=ids[np.argsort(quant[ids])]
 for ch in np.split(order,np.flatnonzero(np.diff(quant[order]))+1):
  if len(ch):g.add(ch.tolist(),float(quant[ch[0]])/255,'REPLACE')
