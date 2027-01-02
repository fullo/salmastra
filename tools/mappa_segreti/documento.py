# Scrive docs/gameplay/mappa-segreti.md e le piante segnate, dai dati di prepara.py
import json,sys,os
from PIL import Image,ImageDraw
D=sys.argv[1]; ic=sys.argv[2]
t=open('sito/livelli.js').read();L=json.loads(t[t.index('['):t.rindex(']')+1])
ARMI=dict(valanga='Valanga',eco='Eco',folgore='Folgore',calamita='Calamita',dischi='Dischi',rosa='Rosa',fascio='Torcia')
COSA=dict(valanga='vaso pesante',eco='scala di cristallo',folgore='meccanismo spento',calamita='grata di ferro',dischi='campana dietro l’angolo',fascio='specchi e lanterna')
BI=dict(A='Mare prosciugato',B='Montagna',C='Grotta',D='Deserto di vetro',E='Città riemersa')
num=lambda v:f'{v:g}'.replace('.',',')
S=.5;K=29/3*S
os.makedirs(D+'/mappa-segreti/piante',exist_ok=True)
def pianta(l,ps):
  r=l['r'];im=Image.open(f"img/{l['id']}_main.png").convert('RGBA');im=im.resize((int(im.width*S),int(im.height*S)),Image.LANCZOS)
  bg=Image.new('RGBA',im.size,(125,72,82,255));bg.alpha_composite(im);d=ImageDraw.Draw(bg)
  def pos(p):return (p['x']-r[0])*K,(r[3]-p['y'])*K-10
  for p in l['o']:
    x,y=pos(p)
    if p['x']>r[2]:continue
    if p['t']=='segreto':d.polygon([(x,y-9),(x+9,y),(x,y+9),(x-9,y)],fill='#ffd23f',outline='#24131f')
    elif p['t'].startswith('lanterna'):d.ellipse([x-8,y-8,x+8,y+8],fill='#ff9a4a' if p['t']=='lanterna' else '#ff4d6d',outline='#24131f')
  for p in ps:
    x,y=pos(p)
    if p['t']=='nuovo':d.polygon([(x,y-12),(x+12,y),(x,y+12),(x-12,y)],fill='#24131f',outline='#ffd23f',width=3);d.text((x,y),p['n'],fill='white',anchor='mm',font_size=13)
    else:
      c={'l':'#58d68d','p':'#ff5d5d'}.get(p.get('ruolo'),'#4fe3ff' if p.get('dopo') else 'white')
      b=[x-17,y-17,x+17,y+17];(d.rectangle if p.get('ruolo') else d.ellipse)(b,fill='#24131f',outline=c,width=3)
      i=Image.open(f"{ic}/{p['t']}.png").convert('RGBA');bg.alpha_composite(i,(max(0,int(x-12)),max(0,int(y-12))))
      d.text((x,y-26),p['n'],fill='white',anchor='mm',font_size=16,stroke_width=3,stroke_fill='#24131f')
  bg.convert('RGB').save(f"{D}/mappa-segreti/piante/{l['id']}.webp",quality=72)
righe=[];tot=dict(n=0,a=0,d=0)
for l in L:
  ps=sorted([p for p in l['pr'] if p.get('voto')!='no'],key=lambda p:p['x'])
  for i,p in enumerate(ps,1):p['n']=str(i)
  pianta(l,ps)
  tot['n']+=sum(p['t']=='nuovo' for p in ps);tot['a']+=sum(p['t']!='nuovo' and not p.get('ruolo') for p in ps);tot['d']+=sum(bool(p.get('dopo')) for p in ps)
  righe+=['',f"### {l['nome']} (`{l['id']}`)",'',f"{BI[l['b']]}. Segreti di oggi: {l['segreti']}.",'',f"![{l['nome']}](mappa-segreti/piante/{l['id']}.webp)",'','| | Che cosa | Dove (x, y) | Quando | Idea |','|---|---|---|---|---|']
  for p in ps:
    if p['t']=='nuovo':c,q='Segreto normale','prima partita'
    elif p.get('ruolo')=='l':c,q=f"**Lezione: {ARMI[p['t']]}**",'prima partita'
    elif p.get('ruolo')=='p':c,q=f"**Passaggio obbligato: {ARMI[p['t']]}**",'prima partita'
    else:c,q=f"{ARMI[p['t']]}, {COSA[p['t']]}",'**solo ripartenza**' if p.get('dopo') else 'prima partita'
    x=p['d']
    if p.get('nota'):x+=f"<br>*Francesco: {' '.join(p['nota'].split())}*"
    if p.get('r'):x+='<br>'+p['r']
    if not p.get('voto') and not p.get('ruolo'):x+='<br>(Non ancora votato da Francesco.)'
    righe.append(f"| {p['n']} | {c} | {num(p['x'])}, {num(p['y'])} | {q} | {x} |")
testa=open('testa.md').read().format(**tot,prima=tot['a']-tot['d'])
open(D+'/mappa-segreti.md','w').write(testa.rstrip()+'\n'+'\n'.join(righe)+'\n')
print(tot)
