-- Run with the unmodified ViceHook 0.38.1 Lua template's tools/test.lua.
local MOD = MOD or "mods/scripts/engine-pop"
local CAR = 0x3111234578ABCDEF  -- preserve all 64 bits
local function car(x, hp, model)
  local v = fake.vehicle(model or CAR, {x=x, y=12, z=20})
  v.hp, v.running, v.changes = hp or 1.0, true, 0
  return v
end

local BIKE, CYCLE = 77, 78
local function scene(single, lang)
  fake.files["config.ini"] = "[EnginePop]\nLanguage=" .. (lang or "ru") .. "\nContinuous=" .. (single and "0" or "1") .. "\n"
  fake.frame_ms = 25
  local mine, blasts = car(0, 0.64), {}
  fake.enter(mine)
  local n = fake.natives
  n["VEHICLE::IS_THIS_MODEL_A_CAR"] = function(model) return model == CAR end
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
  fake.reload()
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
  fake.restart()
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
  fake.restart()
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
  fake.reload()
  car(8)
  pad({lt=1,a=true})
  eq(#hits,0)
  pad({rt=1,a=true})
  eq(#hits,1)
  fake.files["config.ini"]="[EnginePop]\nPad=LT+A\n"
  fake.reload()
  car(22)
  pad({rt=1,a=true})
  eq(#hits,1)
  pad({lt=1,a=true})
  eq(#hits,2)
end)
