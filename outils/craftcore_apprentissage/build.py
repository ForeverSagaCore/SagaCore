import pickle, collections
db=pickle.load(open("/tmp/claude-0/banc/db/db.pkl","rb"))
def T(t):
    c,r=db[t]; return [dict(zip(c,x)) for x in r]
spells={s['Id']:s for s in T("spell_template")}
print([k for k in next(iter(spells.values())).keys() if 'Effect' in k][:40])
def appris(spellid, depth=0):
    s=spells.get(spellid)
    if not s or depth>3: return None
    for i in (1,2,3):
        if s['Effect%d'%i]==36: return s['EffectTriggerSpell%d'%i]
    return None
def cree(sid):
    s=spells.get(sid)
    if not s: return None
    for i in (1,2,3):
        if s['Effect%d'%i]==24: return s['EffectItemType%d'%i]
# trainers
ct={c['Entry']:c for c in T("creature_template")}
print([k for k in next(iter(ct.values())).keys()][:90])
# trainer spells per creature
tpl=collections.defaultdict(list)
for r in T("npc_trainer_template"): tpl[r['entry']].append(r)
formateur={}  # learned spell -> min reqskillvalue
formateurNpc=collections.defaultdict(set)
def noter(npc, r):
    l = appris(r['spell']) or r['spell']
    if r['reqskill']==0: return
    v=r['reqskillvalue']
    if l not in formateur or v<formateur[l][0]: formateur[l]=(v, r['reqskill'])
    formateurNpc[l].add(npc)
for r in T("npc_trainer"): noter(r['entry'], r)
for c in ct.values():
    if c['TrainerTemplateId']:
        for r in tpl.get(c['TrainerTemplateId'],[]): noter(c['Entry'], r)
# vendor
items={i['entry']:i for i in T("item_template")}
vtpl=collections.defaultdict(list)
for r in T("npc_vendor_template"): vtpl[r['entry']].append(r['item'])
vend=collections.defaultdict(set)
for r in T("npc_vendor"): vend[r['item']].add(r['entry'])
for c in ct.values():
    if c['VendorTemplateId']:
        for it in vtpl.get(c['VendorTemplateId'],[]): vend[it].add(c['Entry'])
def appris_par_objet(it):
    i=items.get(it)
    if not i: return None
    for k in (1,2,3,4,5):
        sid=i.get('spellid_%d'%k)
        if sid:
            l=appris(sid)
            if l: return l
    return None
objetRecette={}
for it,i in items.items():
    if i['class']==9:
        l=appris_par_objet(it)
        if l: objetRecette[l]=objetRecette.get(l,[])+[it]
vendeur=collections.defaultdict(set)
for l,its in objetRecette.items():
    for it in its:
        for npc in vend.get(it,()): vendeur[l].add(npc)
# quests rewarding recipe items or spells
qs=T("quest_template")
quete=collections.defaultdict(set)
qk=[k for k in qs[0] if k.startswith('RewItemId') or k.startswith('RewChoiceItemId')]
for q in qs:
    for k in qk:
        it=q[k]
        l=appris_par_objet(it) if it else None
        if l: quete[l].add(q['entry'])
    for k in ('RewSpell','RewSpellCast'):
        if q.get(k):
            l=appris(q[k]) or q[k]
            quete[l].add(q['entry'])
print("formateur",len(formateur),"vendeur",len(vendeur),"quete",len(quete),"objetRecette",len(objetRecette))
for sid in (11456,11450,11452,11449,12609,11448,7259,11453,4942,3453,2333,7258):
    print(sid, spells.get(sid,{}).get('SpellName'), formateur.get(sid), sorted(vendeur.get(sid,()))[:5], sorted(quete.get(sid,()))[:5], objetRecette.get(sid))
pickle.dump(dict(formateur=formateur, formateurNpc=formateurNpc, vendeur=vendeur, quete=quete, objetRecette=objetRecette), open("/tmp/claude-0/banc/db/appr.pkl","wb"))
