import sys, os, json
sys.path.insert(0, "/tmp/claude-0/-home-claude/d5968e04-1900-5168-a38c-2c29721eac69/scratchpad/pages_quetes")
import qdb_loader as charger
loc = sys.argv[1] if len(sys.argv)>1 else "frFR"
L = charger.charger(locale=loc)
src = r'''
local function nb(m) m=tonumber(m) or 0 local n=0 while m>0 do n=n+m%2 m=math.floor(m/2) end return n end
local function nom(db,id) if not id then return nil end local ok,v=pcall(_G[db].Get,id,"name") return ok and v or nil end
local function zone(db,id) local ok,v=pcall(_G[db].Get,id,"zoneID") return ok and v or nil end
local out={}
for _,id in ipairs(QuestDB.GetAllIds()) do
  local rc=QuestDB.Get(id,"requiredClasses") local rs=QuestDB.Get(id,"requiredSkill")
  if (rc and nb(rc)==1) or (type(rs)=="table" and rs[1]) then
    local q={id=id,name=QuestDB.Get(id,"name"),lvl=QuestDB.Get(id,"questLevel"),req=QuestDB.Get(id,"requiredLevel"),cls=rc,races=QuestDB.Get(id,"requiredRaces"),skill=type(rs)=="table" and rs[1] or nil,next=QuestDB.Get(id,"nextQuestInChain"),pre=QuestDB.Get(id,"preQuestSingle"),zone=QuestDB.Get(id,"zoneOrSort"),txt=QuestDB.Get(id,"objectivesText")}
    local sb=QuestDB.Get(id,"startedBy") q.start={} if type(sb)=="table" then for _,n in ipairs(sb[1] or {}) do table.insert(q.start,(nom("NpcDB",n) or "?").."@"..tostring(zone("NpcDB",n))) end for _,o in ipairs(sb[2] or {}) do table.insert(q.start,"obj:"..(nom("ObjectDB",o) or "?")) end for _,i in ipairs(sb[3] or {}) do table.insert(q.start,"item:"..(nom("ItemDB",i) or "?")) end end
    local fb=QuestDB.Get(id,"finishedBy") q.fin={} if type(fb)=="table" then for _,n in ipairs(fb[1] or {}) do table.insert(q.fin,(nom("NpcDB",n) or "?").."@"..tostring(zone("NpcDB",n))) end for _,o in ipairs(fb[2] or {}) do table.insert(q.fin,"obj:"..(nom("ObjectDB",o) or "?")) end end
    local ob=QuestDB.Get(id,"objectives") q.obj={} if type(ob)=="table" then
      for _,c in ipairs(ob[1] or {}) do table.insert(q.obj,"tuer:"..(nom("NpcDB",c[1]) or "?").."x"..tostring(c[2])) end
      for _,c in ipairs(ob[2] or {}) do table.insert(q.obj,"objet:"..(nom("ObjectDB",c[1]) or "?")) end
      for _,c in ipairs(ob[3] or {}) do table.insert(q.obj,"item:"..(nom("ItemDB",c[1]) or "?").."x"..tostring(c[2])) end
    end
    local t={} for k,v in pairs(q) do if type(v)=="table" then local a={} for _,x in ipairs(v) do a[#a+1]=tostring(x) end t[#t+1]=k.."="..table.concat(a," | ") else t[#t+1]=k.."="..tostring(v) end end
    table.sort(t) out[#out+1]=table.concat(t," ## ")
  end
end
return table.concat(out,"\n")
'''
r = L.execute(src.encode())
open(f"quetes_{loc}.txt","wb").write(r)
print(r.count(b"\n")+1)
