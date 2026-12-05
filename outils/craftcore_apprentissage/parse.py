import re, pickle, sys
SQL="/home/claude/ext/classic.sql"
WANT={"spell_template","item_template","npc_trainer","npc_trainer_template","npc_vendor","npc_vendor_template","creature_template","quest_template","locales_creature","locales_item","creature"}
cols={}; rows={t:[] for t in WANT}
cur=None
def parse_values(s):
    out=[]; i=0; n=len(s)
    while i<n:
        if s[i]=='(':
            i+=1; row=[]; 
            while True:
                if s[i]=="'":
                    j=i+1; buf=[]
                    while True:
                        c=s[j]
                        if c=='\\': buf.append(s[j+1]); j+=2; continue
                        if c=="'": break
                        buf.append(c); j+=1
                    row.append(''.join(buf)); i=j+1
                else:
                    j=i
                    while s[j] not in ',)': j+=1
                    v=s[i:j]
                    row.append(None if v=='NULL' else (float(v) if '.' in v or 'e' in v.lower() and not v.startswith('0x') else int(v)) if v not in('',) else v)
                    i=j
                if s[i]==',': i+=1; continue
                if s[i]==')': i+=1; break
            out.append(row)
        else: i+=1
    return out
with open(SQL,encoding='utf-8',errors='replace') as f:
    for line in f:
        m=re.match(r"CREATE TABLE `(\w+)`",line)
        if m: cur=m.group(1); cols[cur]=[]; continue
        if cur and line.startswith("  `"):
            cols[cur].append(line.split('`')[1]); continue
        if line.startswith(") ENGINE"): cur=None; continue
        m=re.match(r"INSERT INTO `(\w+)` VALUES ",line)
        if m and m.group(1) in WANT:
            rows[m.group(1)].extend(parse_values(line[m.end():]))
db={t:(cols[t],rows[t]) for t in WANT}
for t in WANT: print(t,len(rows[t]),len(cols.get(t,[])))
pickle.dump(db,open("/tmp/claude-0/banc/db/db.pkl","wb"))
