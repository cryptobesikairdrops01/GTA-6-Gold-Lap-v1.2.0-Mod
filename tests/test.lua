-- Run with the unmodified ViceHook 0.38.1 Lua template's tools/test.lua.
local MOD = MOD or "mods/scripts/engine-pop"
local CAR = 0x3111234578ABCDEF  -- preserve all 64 bits
local function car(x, hp, model)
  local v = fake.vehicle(model or CAR, {x=x, y=12, z=20})
  v.hp, v.running, v.changes = hp or 1.0, true, 0
  return v
end

local BIKE, CYCLE, QUAD = 77, 78, 0x5111234578ABCDEF
-- The 0.38.1 simulator retains Settings rows across fake.reset/reload.
-- Match the real host, which removes these callbacks before loading a mod.
local function clearSettings()
  fake.settings_tabs, fake.settings_rows = {}, {}
end
local function reload()
  clearSettings()
  fake.reload()
end
local function restart()
  clearSettings()
  fake.restart()
end
local function scene(single, lang)
  clearSettings()
  fake.files["config.ini"] = "[EnginePop]\nLanguage=" .. (lang or "ru") .. "\nContinuous=" .. (single and "0" or "1") .. "\n"
  fake.frame_ms = 25
  local mine, blasts = car(0, 0.64), {}
  fake.enter(mine)
  local n = fake.natives
  n["VEHICLE::IS_THIS_MODEL_A_CAR"] = function(model) return model == CAR end
  n["VEHICLE::IS_THIS_MODEL_A_QUADBIKE"] = function(model) return model == QUAD end
  n["_UNNAMED::IS_THIS_MODEL_A_BIKE"] = function(model) return model == BIKE or model == CYCLE end
  n["_UNNAMED::IS_THIS_MODEL_A_BICYCLE"] = function(model) return model == CYCLE end
  n["PED::GET_VEHICLE_PED_IS_USING"] = function(p, last)
    if p == fake.player then return fake.player_vehicle end
    return p.riding
  end
  n["PED::IS_PED_IN_ANY_VEHICLE"] = function(p) return p == fake.player and fake.player_vehicle ~= nil end
  n["PED::IS_PED_IN_VEHICLE"] = function(p, v) return p == fake.player and v == fake.player_vehicle end
  n["VEHICLE::GET_VEHICLE_ENGINE_HEALTH"] = function(v) return v.hp end
  n["VEHICLE::SET_VEHICLE_ENGINE_HEALTH"] = function(v, hp)
    assert(not v.deleted and not v.dead and hp >= 0 and hp <= 1)
    v.hp, v.changes = hp, v.changes + 1
  end
  n["VEHICLE::SET_VEHICLE_ENGINE_ON"] = function(v, on) v.running = on end
  n["ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME"] = function(v) return v.bone and 1 or -1 end
  n["ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE"] = function(v) return v.bone end
  n["FIRE::ADD_EXPLOSION"] = function(at, tag, size, audible, invisible, shake)
    assert(tag == 57 and size > 0 and size <= 1 and audible and not invisible and shake == 0)
    blasts[#blasts+1] = at
  end
  n["VEHICLE::EXPLODE_VEHICLE"] = function() error("whole vehicle explosion") end
  fake.load(MOD)
  return mine, blasts
end

local function toggle() ok(fake.press("PAGEUP"), "missing toggle") end

test("starts disabled, stops on request and does not enable itself on reload", function()
  local _, hits = scene()
  local parked = car(110)
  fake.frame(50)
  eq(parked.changes, 0)
  toggle()
  fake.frame(32)
  eq(parked.hp, 0)
  toggle()
  local nextCar = car(7)
  fake.frame(60)
  eq(nextCar.changes, 0)
  toggle()
  reload()
  fake.frame(60)
  eq(#hits, 1)
end)

test("protects the current vehicle even beside an identical car and emits one engine blast", function()
  local mine, hits = scene()
  local other = car(2.2)
  other.bone = {x=2.2,y=10.4,z=20.4}
  toggle()
  fake.frame(100)
  eq(mine.changes, 0)
  eq(mine.hp, 0.64)
  eq(mine.running, true)
  eq(other.running, false)
  eq(other.hp, 0)
  eq(#hits, 1)
  eq(hits[1].y, 10.4)
end)

test("excludes bicycles, boats, wrecks, already broken engines and despawned handles", function()
  local mine, hits = scene()
  local bike, dead, broken, gone = car(3,1,CYCLE), car(4), car(5,0), car(6)
  car(30, 1, 99)
  dead.dead, gone.deleted = true, true
  toggle()
  fake.frame(36)
  eq(#hits, 0)
  eq(bike.changes + dead.changes + broken.changes + gone.changes + mine.changes, 0)
end)

local function pick(label)
  for _,row in pairs(fake.settings_rows or {}) do
    if row.label == label then
      eq(fake.settings_tabs[row.tab], "Gold Lap")
      row.fn()
      return
    end
  end
  error("missing settings item " .. label)
end
local function tap(key)
  fake.key(key, true)
  fake.frame()
  fake.key(key, false)
  fake.frame()
end

test("a press affects both cars and motorbikes once and skips the player's motorcycle", function()
  local _, hits = scene(true)
  local mine, other = car(50,1,BIKE), car(51,1,BIKE)
  fake.enter(mine)
  toggle()
  fake.frame(25)
  eq(other.hp,0)
  eq(mine.changes,0)
  eq(#hits,2)
  local later = car(70)
  fake.frame(80)
  eq(later.changes,0)
  toggle()
  fake.frame(30)
  eq(later.hp,0)
  eq(#hits,3)
end)

test("settings capture saves a key without detonating anything, survives restart", function()
  local mine, hits = scene(true)
  local other = car(40)
  pick("Назначить клавишу")
  fake.frame(20)
  tap("K")
  fake.frame(20)
  eq(other.changes,0)
  eq(fake.press("PAGEUP"),false)
  ok(fake.press("K"))
  fake.frame(30)
  eq(#hits,1)
  ok(fake.files["config.ini"]:find("K",1,true))
  restart()
  fake.enter(car(8))
  local target = car(10)
  fake.frame(20)
  ok(fake.press("K"))
  fake.frame(20)
  eq(target.hp,0)
end)

test("quick capture cancels, times out and rejects its own key", function()
  local _, hits = scene(true)
  car(40)
  ok(fake.press("PAGEDOWN"))
  fake.frame(20)
  tap("PAGEDOWN")
  tap("ESCAPE")
  fake.frame(10)
  ok(fake.press("PAGEDOWN"))
  fake.frame(510)
  tap("J")
  eq(fake.press("J"), false)
  eq(#hits,0)
  toggle()
  fake.frame(30)
  eq(#hits,1)
end)

test("mode is saved, a settings change stops the ongoing wave, reset restores defaults", function()
  local _, hits = scene(true)
  pick("Клавиатура · вкл/выкл")
  fake.frame(20)
  toggle()
  fake.frame(40)
  local other = car(20)
  fake.frame(40)
  eq(other.hp,0)
  pick("Клавиатура · одна волна")
  local nextCar = car(40)
  fake.frame(40)
  eq(nextCar.changes, 0)
  ok(fake.press("PAGEDOWN"))
  fake.frame(20)
  tap("NUMPAD3")
  fake.frame(20)
  eq(fake.press("PAGEUP"),false)
  pick("Сбросить настройки")
  fake.frame(20)
  toggle()
  fake.frame(20)
  eq(#hits,2)
  local parked = car(64)
  fake.frame(45)
  eq(parked.changes, 0)
end)

test("suspends on foot, on a missing vehicle and during transitions", function()
  local mine, hits = scene()
  local target = car(4)
  fake.enter(nil)
  toggle()
  fake.frame(32)
  fake.enter(mine)
  mine.deleted = true
  fake.frame(32)
  mine.deleted = false
  for _, flag in ipairs({"paused","switching","cutscene","loading","dead","not_ready"}) do
    fake.game_states = {[flag]=true}
    fake.frame(20)
  end
  eq(target.changes, 0)
  fake.game_states = {}
  fake.frame(30)
  eq(#hits, 1)
end)

test("getting into a car disabled by the mod restores its previous engine health", function()
  local old, hits = scene()
  local nextCar = car(10, 0.73)
  toggle()
  fake.frame(36)
  eq(nextCar.hp, 0)
  fake.enter(nil)
  fake.frame(20)
  eq(old.changes, 0)
  fake.enter(nextCar)
  fake.frame(60)
  eq(nextCar.hp, 0.73)
  eq(nextCar.running, true)
  eq(old.hp, 0)
  eq(#hits, 2)
end)

test("the car selected between batches is never targeted, traffic is processed in bounded batches", function()
  local _, hits = scene()
  local vehicles = {}
  for i=1,130 do vehicles[i] = car(i*4) end
  toggle()
  -- The first batch can start on the very first frame. Measure the per-frame
  -- bound directly instead of assuming where a 120 ms interval begins.
  for i=1,6 do
    local before = #hits
    fake.frame()
    ok(#hits - before <= 5, "burst exceeded five in one frame")
  end
  ok(#hits > 0)
  fake.enter(vehicles[125])
  vehicles[126].deleted = true
  fake.frame(250)
  eq(vehicles[125].changes, 0)
  eq(vehicles[126].changes, 0)
  eq(#hits, 129)
  local fresh = car(8)
  fake.frame(120)
  eq(fresh.hp, 0)
  eq(#hits, 130)
end)

test("sees traffic through a driver and avoids duplicate passenger hits", function()
  local _, hits = scene()
  local hidden = car(50)
  table.remove(fake.entities)
  for i=1,2 do
    local person = fake.vehicle(1)
    person.kind, person.riding = "ped", hidden
  end
  toggle()
  fake.frame(50)
  eq(hidden.hp, 0)
  eq(#hits, 1)
end)

test("a missing or invalid engine bone uses a local position at the front", function()
  local _, hits = scene()
  local a, b = car(23), car(41)
  b.bone = {x=0,y=0,z=0}
  toggle()
  fake.frame(32)
  eq(#hits, 2)
  for _,p in ipairs(hits) do
    ok((p.x==23 or p.x==41) and p.y>12 and p.y<15 and p.z>=20)
  end
end)

test("stops a batch if the player vehicle changes unexpectedly", function()
  local mine, hits = scene()
  local second = car(30)
  local calls = 0
  fake.natives["PED::GET_VEHICLE_PED_IS_USING"] = function(p)
    if p ~= fake.player then return nil end
    calls = calls+1
    if calls == 1 then return mine end
    fake.enter(second)
    return second
  end
  toggle()
  fake.frame(40)
  eq(second.changes, 0)
  eq(mine.hp, 0)
  eq(#hits, 1)
end)

test("engine hotkey does not fire during capture or on held-key repeat", function()
  local _, hits = scene(true)
  car(31)
  ok(fake.press("PAGEDOWN"))
  fake.frame(15)
  fake.key("PAGEUP",true)
  toggle()
  fake.frame(2)
  toggle()
  fake.frame(25)
  eq(#hits,0)
  fake.key("PAGEUP",false)
  fake.frame()
  toggle()
  fake.frame(32)
  eq(#hits,1)
end)

test("a missing vehicle list does not turn off the whole script", function()
  local _, hits = scene(true)
  car(18)
  fake.world_off = "not ready"
  toggle()
  fake.frame(12)
  eq(#hits,0)
  fake.world_off = nil
  toggle()
  fake.frame(40)
  eq(#hits,1)
end)

test("a failed native on one traffic entity cannot break the other targets", function()
  local _, hits = scene(true)
  local bad, good = car(15), car(33)
  fake.natives["VEHICLE::GET_VEHICLE_ENGINE_HEALTH"] = function(v)
    if v == bad then error("unloaded") end
    return v.hp
  end
  toggle()
  fake.frame(40)
  eq(bad.changes,0)
  eq(good.hp,0)
  eq(#hits,1)
end)

test("manual repair is respected on takeover and only mod damage is restored", function()
  local _,hits = scene(true)
  local repaired = car(15, 0.5)
  toggle()
  fake.frame(20)
  repaired.hp=0.93
  fake.enter(repaired)
  fake.frame(20)
  eq(repaired.hp,0.93)
  eq(#hits,1)
end)

test("a single press on foot does not queue a wave for later", function()
  local mine,hits = scene(true)
  car(11)
  fake.enter(nil)
  toggle()
  fake.frame(16)
  fake.enter(mine)
  fake.frame(45)
  eq(#hits,0)
end)

test("the captured key stays blocked up to release", function()
  local _, hits = scene(true)
  car(31)
  ok(fake.press("PAGEDOWN"))
  fake.frame(15)
  fake.key("F",true)
  fake.frame(3)
  eq(fake.blocked[1],"F")
  ok(fake.press("F"))
  fake.frame(22)
  eq(#hits,0)
  fake.key("F",false)
  fake.frame()
  eq(#fake.blocked,0)
  ok(fake.press("F"))
  fake.frame(22)
  eq(#hits,1)
end)

test("a recycled entity referencing another model is not permanently skipped", function()
  local _, hits = scene(true)
  local other = car(16)
  toggle()
  fake.frame(40)
  eq(#hits,1)
  other.model, other.hp = BIKE, 1
  toggle()
  fake.frame(40)
  eq(#hits,2)
end)

test("continuous mode tolerates a temporary lack of world data and resumes on its own", function()
  local _, hits = scene()
  car(43)
  fake.world_off = "world busy"
  toggle()
  fake.frame(50)
  eq(#hits,0)
  fake.world_off = nil
  fake.frame(55)
  eq(#hits,1)
end)

local function pad(buttons, frames)
  fake.pad_state = buttons
  fake.frame(frames or 20)
end

test("RT+A disables a distinct quad model, spares my identical ATV and restores on takeover", function()
  local mine, hits = scene(true)
  mine.model = QUAD
  local rival = car(14,0.82,QUAD)
  pad({rt=1,a=true})
  eq(rival.hp,0)
  eq(rival.running,false)
  eq(mine.changes,0)
  eq(#hits,1)
  ok(math.abs(hits[1].y-12) < 0.6)
  pad({},2)
  fake.enter(rival)
  fake.frame(12)
  eq(rival.hp,0.82)
  eq(rival.running,true)
end)

test("a quad found through its rider still gets exactly one burst and bicycles are excluded", function()
  local _, hits = scene(true)
  local quad = car(17,1,QUAD)
  table.remove(fake.entities)
  for i=1,2 do
    local rider = fake.vehicle(1)
    rider.kind, rider.riding = "ped", quad
  end
  local bicycle = car(15,1,CYCLE)
  toggle()
  fake.frame(15)
  eq(quad.changes,1)
  eq(bicycle.changes,0)
  eq(#hits,1)
end)

test("the optional quad check cannot prevent car or motorbike bursts", function()
  local _, hits = scene(true)
  fake.natives["VEHICLE::IS_THIS_MODEL_A_QUADBIKE"] = function() error("unknown model") end
  car(1,1,99)
  car(2,1,CAR)
  car(3,1,BIKE)
  toggle()
  fake.frame(12)
  eq(#hits,2)
end)

local function commands(name)
  local count = 0
  for _, e in ipairs(fake.emitted) do if e.name == "goldlap.timer." .. name then count = count+1 end end
  return count
end
local function acknowledge(s) fake.event("goldlap.timer.state", '"' .. s .. '"') end

test("LT+A works on foot without traffic, pauses once per press and resumes on the next", function()
  local _, hits = scene(true,"en")
  fake.enter(nil)
  car(21)
  pad({a=true,lt=0.2})
  pad({lt=1})
  eq(commands("toggle"),0)
  pad({lt=0.9,a=true},1)
  eq(commands("toggle"),1)
  eq(fake.pad_blocked.a,true)
  eq(fake.pad_blocked.lt,nil)
  acknowledge("paused")
  pad({lt=0.47,a=true},3)
  pad({lt=0.85,a=true},90)
  eq(commands("toggle"),1)
  ok(fake.last_note():find("paused"))
  eq(#fake.draws>0,true)
  pad({lt=1},1)
  pad({lt=1,a=true},1)
  eq(commands("toggle"),2)
  acknowledge("running")
  pad({lt=1,a=true},30)
  ok(fake.last_note():find("resumed"))
  eq(#fake.draws,0)
  eq(#hits,0)
end)

test("ambiguous trigger chord prioritizes the timer and cannot cause an accidental blast",function()
  local _, hits = scene(true)
  car(13)
  pad({lt=1,rt=1,a=true},2)
  acknowledge("paused")
  pad({rt=1,a=true},20)
  eq(commands("toggle"),1)
  eq(#hits,0)
  pad({rt=1},2)
  pad({rt=1,a=true},5)
  eq(#hits,1)
  eq(commands("toggle"),1)
  pick("Возобновить таймеры")
  eq(commands("resume"),1)
end)

test("timer input is suppressed until release after menus, capture and QR",function()
  scene(true,"en")
  local chord = {a=true,lt=1}
  fake.game_states = {pause_menu=true}
  pad(chord,5)
  fake.game_states = {}
  pad(chord,12)
  eq(commands("toggle"),0)
  pad({},2)
  pick("Support the author · QR")
  pad({},4)
  pad({a=true,lt=1,b=true},2)
  pad(chord,4)
  eq(commands("toggle"),0)
  pad({},2)
  pick("Bind controller combo")
  pad({},15)
  pad({lt=1,a=true,back=true},2)
  pad(chord,4)
  eq(commands("toggle"),0)
  pad({},1)
  pad(chord,1)
  eq(commands("toggle"),1)
end)

test("without an ASI response there is a warning, no paused badge and engines still work",function()
  local _, hits = scene(true,"en")
  car(8)
  pad({a=true,lt=1},95)
  eq(commands("toggle"),1)
  eq(fake.last_note(),"No reply from GoldLapTimer.asi")
  eq(#fake.draws,0)
  pad(nil,1)
  pad({a=true,rt=1},20)
  eq(#hits,1)
end)

test("a legacy LT+A engine binding moves the timer to RT+A without rewriting config",function()
  local _, hits = scene(true,"en")
  fake.files["config.ini"]="[EnginePop]\nPad=LT+A\n"
  reload()
  car(8)
  pad({rt=1,a=true},3)
  eq(commands("toggle"),1)
  eq(#hits,0)
  acknowledge("unavailable")
  pad({},2)
  ok(fake.last_note():find("unavailable"))
  pad({lt=1,a=true},10)
  eq(#hits,1)
  eq(commands("toggle"),1)
end)

test("timer refusals show an actionable reason, permit retry and never draw a pause badge",function()
  scene(true,"en")
  for i,reason in ipairs({"busy","unsupported","conflict","read_error"}) do
    pad({lt=1,a=true},2)
    eq(commands("toggle"),i)
    acknowledge(reason)
    pad({},2)
    local detail=({busy="have control",unsupported="requires GTA VI 1.0.2.1",conflict="other timer mods",read_error="Cannot read timer"})[reason]
    ok(fake.last_note():find(detail,1,true),reason .. " reason missing")
    eq(#fake.draws,0)
  end
  pad({lt=1,a=true},2)
  eq(commands("toggle"),5)
  acknowledge("paused")
  pad({},2)
  ok(#fake.draws>0)
end)

test("Russian controls and overlay show both combos, a safety release clears the badge",function()
  scene(true,"ru")
  pick("Показать настройки")
  ok(fake.last_note():find("RT+A",1,true))
  ok(fake.last_note():find("LT+A",1,true))
  pad({a=true,lt=1},1)
  acknowledge("paused")
  pad({},2)
  ok(fake.draws[2].text:find("ТАЙМЕР НА ПАУЗЕ",1,true))
  ok(fake.draws[2].text:find("LT+A",1,true))
  acknowledge("auto")
  pad({},3)
  eq(#fake.draws,0)
  ok(fake.last_note():find("автоматически",1,true))
end)

test("shipped config uses English menus, timer messages and the pause badge",function()
  scene(true,"ru")
  local file = assert(io.open(MOD .. "/config.ini","r"))
  fake.files["config.ini"] = file:read("*a")
  file:close()
  restart()
  local expected = {
    ["Support the author · QR"]=true, ["Bind controller combo"]=true,
    ["Bind keyboard key"]=true, ["Language / Язык · English"]=true,
    ["Keyboard · toggle"]=true, ["Show controls"]=true,
    ["Resume timers"]=true, ["Reset controls"]=true
  }
  for _,row in pairs(fake.settings_rows) do
    ok(expected[row.label],"unexpected menu row " .. row.label)
    expected[row.label] = nil
  end
  eq(next(expected),nil)
  pick("Show controls")
  ok(fake.last_note():find("LT+A · timer",1,true))
  pad({lt=1,a=true},1)
  acknowledge("paused")
  pad({},2)
  eq(fake.last_note(),"Timers paused · LT+A")
  eq(fake.draws[2].text,"TIMER PAUSED  ·  LT+A")
  pick("Resume timers")
  acknowledge("running")
  pad({},2)
  eq(fake.last_note(),"Timers resumed")
  acknowledge("paused")
  acknowledge("auto")
  pad({},2)
  eq(fake.last_note(),"Timers resumed automatically")
  acknowledge("unavailable")
  pad({},2)
  eq(fake.last_note(),"Timer control unavailable · Check ViceHook.log")
end)

test("language changes on the next frame, keeps a paused timer and survives restart",function()
  scene(true,"en")
  fake.files["config.ini"]="[EnginePop]\nKey=F8\nPad=RT+B\nContinuous=1\n"
  restart()
  acknowledge("paused")
  pad({},2)
  ok(fake.draws[2].text:find("TIMER PAUSED",1,true))
  pick("Language / Язык · English")
  pad({},2)
  eq(fake.last_note(),"Язык · Русский")
  ok(fake.draws[2].text:find("ТАЙМЕР НА ПАУЗЕ",1,true))
  eq(commands("resume"),0)
  pick("Показать настройки")
  for _,s in ipairs({"F8","RT+B","вкл/выкл","LT+A"}) do ok(fake.last_note():find(s,1,true)) end
  for _,s in ipairs({"Language=ru","Key=F8","Pad=RT+B","Continuous=1"}) do
    ok(fake.files["config.ini"]:find(s,1,true))
  end
  acknowledge("running")
  pad({},2)
  eq(fake.last_note(),"Таймеры запущены")
  restart()
  pick("Language / Язык · Русский")
  fake.frame(2)
  eq(fake.last_note(),"Language · English")
  ok(fake.files["config.ini"]:find("Language=en",1,true))
  pick("Show controls")
  ok(fake.last_note():find("LT+A · timer",1,true))
  restart()
  pick("Keyboard · one wave")
  fake.frame(2)
  pick("Keyboard · toggle")
end)

test("repeated language switches keep eight unique rows and translate the QR and engine messages",function()
  scene(true,"en")
  for i=1,10 do
    pick(i%2==1 and "Language / Язык · English" or "Language / Язык · Русский")
    fake.frame(2)
    local seen,n={},0
    for _,row in pairs(fake.settings_rows) do
      ok(not seen[row.label])
      seen[row.label]=true
      n=n+1
    end
    eq(n,8)
  end
  pick("Language / Язык · English")
  fake.frame(2)
  pick("Поддержать автора · QR")
  fake.frame(3)
  local translated = false
  for _,draw in ipairs(fake.draws) do
    if draw.text=="Поддержать автора" then translated=true end
  end
  ok(translated)
  tap("ESCAPE")
  fake.enter(nil)
  toggle()
  ok(fake.last_note():find("Сядь",1,true))
  pick("Сбросить настройки")
  fake.frame(2)
  ok(fake.files["config.ini"]:find("Language=ru",1,true))
end)

test("reloading a paused mod asks the timer plugin to resume",function()
  scene(true)
  pad({a=true,lt=1},1)
  acknowledge("paused")
  pad({},2)
  reload()
  eq(commands("resume"),1)
  pad({},3)
  eq(#fake.draws,0)
end)

test("only a confirmed pause sends periodic keepalive events",function()
  scene(true)
  fake.frame_ms=1000
  fake.frame(25)
  eq(commands("alive"),0)
  acknowledge("paused")
  fake.frame(25)
  local beats = commands("alive")
  ok(beats >= 1 and beats <= 3)
  acknowledge("running")
  fake.frame(25)
  eq(commands("alive"),beats)
end)

test("RT plus A holds fire, no left trigger, A alone or light trigger pressure", function()
  local mine, hits = scene(true)
  local target = car(33)
  pad({a=true})
  pad({rt=1})
  pad({a=true,lt=1})
  pad({a=true,rt=0.15})
  eq(#hits,0)
  eq(fake.pad_blocked.a,nil)
  pad({a=true,rt=0.8})
  eq(#hits,1)
  eq(fake.pad_blocked.a,true)
  eq(fake.pad_blocked.rt,nil)
  eq(mine.changes,0)
  eq(target.hp,0)
  local motorbike = car(37,1,BIKE)
  fake.frame(35)
  eq(motorbike.hp,0)
  eq(#hits,2)
  pad({rt=1},1)
  local after = car(44)
  fake.frame(60)
  eq(after.changes,0)
  eq(fake.pad_blocked.a,nil)
  pad({a=true,rt=1})
  eq(after.hp,0)
end)

test("release, disconnect or a menu stops even the very next batch", function()
  local _, hits = scene(true)
  for i=1,90 do car(i) end
  for _,reason in ipairs({"rt","a","unplug","pause_menu"}) do
    local before = #hits
    pad({a=true,rt=1},5)
    ok(#hits > before)
    local atRelease = #hits
    if reason == "rt" then pad({a=true},25)
    elseif reason == "a" then pad({rt=1},25)
    elseif reason == "unplug" then pad(nil,25)
    else
      fake.game_states = {pause_menu=true}
      pad({a=true,rt=1},5)
      fake.game_states = {}
      fake.frame(20)
      pad({},1)
    end
    eq(#hits, atRelease, reason)
  end
end)

test("gamepad capture waits for neutral, saves a combo and never detonates on selection", function()
  local _,hits = scene(true)
  car(30)
  pick("Назначить на геймпаде")
  pad({a=true,rt=1})
  eq(#hits,0)
  pad({},2)
  pad({lt=1,x=true})
  eq(#hits,0)
  ok(fake.files["config.ini"]:find("LT+X",1,true))
  pad({},2)
  pad({rt=1,a=true})
  eq(#hits,0)
  restart()
  fake.enter(car(12))
  local target = car(42)
  pad({},3)
  pad({lt=1,x=true})
  eq(target.hp,0)
  pad({},1)
  pick("Сбросить настройки")
  local fresh = car(55)
  pad({},3)
  pad({rt=1,a=true})
  eq(fresh.hp,0)
end)

test("holding RT+A while walking neither blocks A nor queues an activation on entry", function()
  local mine,hits = scene(true)
  car(43)
  fake.enter(nil)
  pad({rt=1,a=true})
  eq(fake.pad_blocked.a,nil)
  fake.enter(mine)
  fake.frame(30)
  eq(#hits,0)
  pad({},1)
  pad({rt=1,a=true})
  eq(#hits,1)
end)

local function displayed()
  local image, lines = nil, {}
  for _,draw in ipairs(fake.draws) do
    if draw.kind == "image" then image = draw end
    if draw.kind == "text" then lines[#lines+1] = draw.text end
  end
  return image, table.concat(lines, " ")
end

test("support is opt-in, displays the QR square and wallet address on wide and narrow windows", function()
  scene(true,"en")
  fake.frame(5)
  eq(displayed(), nil)
  pick("Support the author · QR")
  fake.game_states = {pause_menu=true}
  fake.frame(5)
  eq(displayed(), nil)
  fake.game_states = {}
  for _,size in ipairs({{1280,720},{1920,1080},{3440,1440},{1024,768},{800,1000}}) do
    fake.screen = size
    fake.frame(6)
    local q, text = displayed()
    ok(q and q.id == fake.textures["support.png"],"support QR missing")
    ok(q.x > 0 and q.y > 0 and q.x+q.w < 1 and q.y+q.h < 1)
    ok(math.abs(q.w*size[1] - q.h*size[2]) < 0.1)
    ok(text:gsub("%s",""):find("0x2ef42d1272dec1b774646cf5299b84bc498cf785",1,true))
    ok(text:find("EVM",1,true))
  end
  tap("ESCAPE")
  eq(displayed(), nil)
end)

test("support stops traffic, B closes it without activating a held combo", function()
  local _,hits = scene(true)
  car(22)
  pick("Поддержать автора · QR")
  pad({})
  ok(displayed())
  toggle()
  pad({rt=1, a=true})
  eq(#hits,0)
  pad({rt=1, a=true, b=true},3)
  eq(displayed(),nil)
  pad({rt=1, a=true})
  eq(#hits,0)
  pad({},2)
  pad({rt=1, a=true})
  eq(#hits,1)
end)

test("support closes after a minute and does not change the stored controls", function()
  scene(true)
  local config = fake.files["config.ini"]
  pick("Поддержать автора · QR")
  fake.frame(16)
  ok(displayed())
  fake.frame_ms=1000
  fake.frame(62)
  eq(displayed(),nil)
  eq(fake.files["config.ini"],config)
end)

test("a bad pad setting falls back to RT+A and a custom LT+A binding still works", function()
  local _,hits = scene(true)
  fake.files["config.ini"]="[EnginePop]\nPad=incorrect\n"
  reload()
  car(8)
  pad({lt=1,a=true})
  eq(#hits,0)
  pad({rt=1,a=true})
  eq(#hits,1)
  fake.files["config.ini"]="[EnginePop]\nPad=LT+A\n"
  reload()
  car(22)
  pad({rt=1,a=true})
  eq(#hits,1)
  pad({lt=1,a=true})
  eq(#hits,2)
end)
