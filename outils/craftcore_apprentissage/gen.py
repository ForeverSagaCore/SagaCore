import pickle, collections
db=pickle.load(open("/tmp/claude-0/banc/db/db.pkl","rb"))
a=pickle.load(open("/tmp/claude-0/banc/db/appr.pkl","rb"))
def T(t):
    c,r=db[t]; return [dict(zip(c,x)) for x in r]
spells={s['Id']:s for s in T("spell_template")}
PROF={164,165,171,197,202,333,185,129,356,186,182,393}
def cree(sid):
    s=spells.get(sid)
    if not s: return None
    for i in (1,2,3):
        if s['Effect%d'%i]==24: return s['EffectItemType%d'%i]
    return None
def estmetier(sid):
    # tradeskill: creates an item or enchant (effect 53)
    s=spells.get(sid)
    if not s: return False
    return any(s['Effect%d'%i] in (24,53,157) for i in (1,2,3))
form={sid:v for sid,(v,sk) in a['formateur'].items() if sk in PROF and estmetier(sid)}
obj={sid:its[0] for sid,its in a['objetRecette'].items() if estmetier(sid)}
vend={sid:sorted(n) for sid,n in a['vendeur'].items() if sid in obj}
que={sid:sorted(q) for sid,q in a['quete'].items() if estmetier(sid)}
ct={c['Entry']:c for c in T("creature_template")}
qt={q['entry']:q for q in T("quest_template")}
pnj=set(n for l in vend.values() for n in l)
qq=set(q for l in que.values() for q in l)
def esc(s): return s.replace('\\','\\\\').replace('"','\\"')
L=[]
L.append("local _, NS = ...\n")
L.append("-- Genere depuis la base du jeu d'origine (cmangos classic-db, GPL-2.0) par")
L.append("-- outils/craftcore_apprentissage.py. Pour chaque recette (son sort de fabrication) :")
L.append("--   FORMATEUR[id] = rang requis chez le formateur (enseignee par un formateur) ;")
L.append("--   OBJET_RECETTE[id] = objet qui l'enseigne (marchand, quete ou butin) ;")
L.append("--   VENDEURS[id] = pnj qui vendent cet objet ; QUETES[id] = quetes qui le donnent.")
L.append("-- Une recette absente de FORMATEUR n'est PAS enseignee par un formateur.\n")
L.append("NS.donnees = NS.donnees or {}")
def tab(nom, d, f):
    L.append("NS.donnees.%s = {"%nom)
    for k in sorted(d): L.append("    [%d] = %s,"%(k,f(d[k])))
    L.append("}")
tab("FORMATEUR", form, str)
tab("OBJET_RECETTE", obj, str)
tab("VENDEURS", vend, lambda l: "{"+",".join(map(str,l))+"}")
tab("QUETES", que, lambda l: "{"+",".join(map(str,l))+"}")
tab("NOMS_PNJ", {n:ct[n]['Name'] for n in pnj if n in ct}, lambda s:'"%s"'%esc(s))
tab("NOMS_QUETES", {q:qt[q]['Title'] for q in qq if q in qt}, lambda s:'"%s"'%esc(s))
open("/home/claude/sagacore/CraftCore/Recipes/Apprentissage.lua","w").write("\n".join(L)+"\n")
print(len(form),len(obj),len(vend),len(que),len(pnj),len(qq))
