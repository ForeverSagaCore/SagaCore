import sys, re
sys.path.insert(0,".")
from textes import T
LANG=["frFR","enUS","deDE","esES","itIT","ruRU","zhCN"]
ids={}
for l in open("quetes_enUS.txt",encoding="utf-8"):
    d=dict(x.split("=",1) for x in l.rstrip("\n").split(" ## ") if "=" in x)
    ids.setdefault(d["name"],[]).append((int(d["id"]), d.get("obj","")!=""))
def q(s): return '"'+s.replace("\\","\\\\").replace('"','\\"')+'"'
out=["-- Conseils ecrits a la main pour les quetes de classe dont la base ne dit",
"-- pas tout (ou trouver, quoi faire, en groupe ou seul). Genere par",
"-- outils/conseils (textes recoupes avec les guides de classe Icy Veins,",
"-- Classic et Forever, et la QuestieDB). Lu par Core/Explications.lua.",
"local _, NS = ...","","local T = {}"]
assign={}; n=0
for nom, variantes in T.items():
    if nom not in ids: print("ABSENT", nom); continue
    for k,(quand, langues) in enumerate(variantes):
        assert len(langues)==7, nom
        for s in langues: assert "—" not in s and "–" not in s, (nom, s)
        n+=1; cle=f"t{n}"
        out.append(f"T.{cle} = {{ "+", ".join(f"{L} = {q(s)}" for L,s in zip(LANG,langues))+" }")
        for i,aobj in ids[nom]:
            if quand=="objets" and not aobj: continue
            if quand=="parler" and aobj: continue
            assign[i]=cle
out.append("")
out.append("NS.conseilsQuetes = {")
for i in sorted(assign): out.append(f"    [{i}] = T.{assign[i]},")
out.append("}")
open(sys.argv[1],"w",encoding="utf-8").write("\n".join(out)+"\n")
print(n,"textes",len(assign),"quetes")
