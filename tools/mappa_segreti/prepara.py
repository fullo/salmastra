import json
from PIL import Image
from concurrent.futures import ThreadPoolExecutor
from proposte import P
from risposte import RISPOSTE,AGGIUNTE
DA=dict(rosa='A',dischi='A',fascio='A',valanga='B',eco='C',folgore='D',calamita='E')
R=json.load(open('riquadri.json'))
VOTI=json.load(open('voti.json'))  # voti e note di Francesco, dalla pagina
N={'livello1':[(150,-3,"Ai piedi del relitto, nel lungo tratto senza segreti prima del cimitero di navi."),(558,-8,"Alla base della duna grande, in mezzo al tratto più lungo senza segreti.")],
'livello2':[(199,1,"Sull'isola in mezzo alla gola: bisogna lasciare il carrello e rinunciare alla corsa.")],
'livello3':[(456,-2,"Subito dopo il ponte di catene, sotto una cassa da spostare.")],
'b_livello1':[(326,16,"Una cavità dentro la salita, dietro una parete falsa.")],
'b_livello2':[(289,13,"Dietro una cornice della prima cresta ventosa.")],
'b_livello3':[(318,10,"Sopra la tettoia di ghiaccio, da raggiungere saltando dalla cima.")],
'c_livello1':[(303,-5,"In una nicchia lungo la risalita dalla gola.")],
'c_livello2':[(272,9,"Dietro un fungo, all'uscita dalla galleria delle radici.")],
'c_livello3':[(392,-2,"Fra le punte di cristallo, prima della traversata.")],
'd_livello1':[(295.5,-9,"Su una mensola sotto il bordo del vetro.")],
'd_livello2':[(271,20,"In cima al masso sospeso.")],
'd_livello3':[(315.5,11.5,"Sulla mensola sotto la volta delle lenti.")],
'e_livello1':[(199,10.4,"Sul tetto della loggia.")],
'e_livello2':[(233.5,7,"Nell'angolo cieco in fondo alla sala delle pompe.")],
'e_livello3':[(492,11.6,"Sotto il ponteggio, prima della discesa nel bacino.")]}
AR={'scala_d_eco':'eco','porta_di_folgor':'folgore','e1_saracinesca':'calamita','e3_saracinesca':'calamita'}
B=dict(zip(['livello','b_','c_','d_','e_'],'ABCDE'))
out=[]
for l,ps in P.items():
  d=json.load(open(l+'.json'));r=R[l];o=[]
  for x in d['oggetti']:
    if x['t'] in('segreto','lanterna','lanterna_mostri','officina','salvataggio','velo'):
      n=x.get('id','')
      a=next((v for k,v in AR.items() if k in n),None)
      for p in('l3_','b1_','b3_','c1_','c3_','d1_','d3_','e1_','e3_'):n=n.removeprefix(p)
      n=n.replace('dell_','dell’').replace('_d_eco',' d’Eco').replace('_l_orlo',' l’orlo').replace('_',' ')
      o.append(dict(t=x['t'],x=x['x'],y=x['y'],n=n[:1].upper()+n[1:],**({'p':x['premio']} if 'premio' in x else {}),**({'m':1} if x.get('murata') else {}),**({'a':a} if a else {})))
  pr=[dict(k=f'{l}-{i}',t=a,x=x,y=y,d=t) for i,(a,x,y,g,t) in enumerate(ps)]+[dict(k=f'{l}-n{i}',t='nuovo',x=x,y=y,d=t) for i,(x,y,t) in enumerate(N[l])]
  b=B[l[:2] if l[1]=='_' else 'livello']
  pr+=[dict(k=k,t=a,x=x,y=y,d=t,ruolo=ru) for k,ll,a,x,y,t,ru in AGGIUNTE if ll==l]
  for p in pr:
    if p['k'] in RISPOSTE:p['r']=RISPOSTE[p['k']]
    if p['k'] in('b_livello1-2','d_livello1-3'):p['ruolo']='l'
    if p['k'] in VOTI:p.update(voto=VOTI[p['k']]['voto'],nota=VOTI[p['k']]['nota'].strip(),x=VOTI[p['k']]['x'],y=VOTI[p['k']]['y'])
    if p['t'] in DA and DA[p['t']]>b:p['dopo']=1
  if b in 'BCDE' and l.endswith('3'):
    for q in o:
      if q['t']=='lanterna':q['g']=1  # brilla se mancano pezzi dell'arma
  out.append(dict(id=l,b=B[l[:2] if l[1]=='_' else 'livello'],nome=d['nome'],segreti=d['segreti'],zone=[[max(z[0],r['main'][0]),z[1]] for z in d['zone']],arena=d['fine']['ARENA_X0'],r=r['main'],stanza=r.get('stanza'),o=o,pr=pr))
open('sito/livelli.js','w').write('const LIVELLI = [\n'+',\n'.join(json.dumps(x,ensure_ascii=False,separators=(',',':')) for x in out)+'\n];\n')
def w(a):
  Image.open(f'img/{a}.png').save(f'sito/img/{a}.webp',quality=78,method=4)
import sys
if 'img' in sys.argv:
 with ThreadPoolExecutor(4) as e:list(e.map(w,[f'{l}_{k}' for l,r in R.items() for k in r]))
print(sum(x['segreti'] for x in out),sum(len(x['pr']) for x in out),sum(1 for x in out for p in x['o'] if p.get('a')))
