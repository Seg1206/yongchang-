exec(open('work/importhero.py',encoding='utf-8-sig').read().split('par=np.arange')[0])
for z0 in [0,.018,.032,.048,.061,.068]:
 for k in [0,1]:
  q=v[(v[:,2]>=z0)&(v[:,2]<z0+.006)&((v[:,0]>.044)==k)]
  if len(q):print(z0,k,q.min(0),q.max(0))
