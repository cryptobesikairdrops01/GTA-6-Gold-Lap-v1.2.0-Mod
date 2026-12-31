-- GTA VI 1.0.2.1 / ViceHook 0.38.1. Use live script entities, never model names for identity.
local n = vh.native
local tr = require("language").text
local engineBone = vh.joaat("engine")
local ENGINE_TAG = 57  -- EXP_TAG_CAR_ENGINE. Never call EXPLODE_VEHICLE.
local MAX_BLASTS, MAX_CHECKS = 5, 36
local affected = {}
local pass, repeating, nextPass
local traffic = {}

local function alive(e)
  return e and n("ENTITY::DOES_ENTITY_EXIST", e) and not n("ENTITY::IS_ENTITY_DEAD", e)
end

local function current(ped)
  return n("PED::GET_VEHICLE_PED_IS_USING", ped, false)
end

local function player()
  local state = vh.game_state()
  if not state or not state.free then return end
  local ped = n("PLAYER::PLAYER_PED_ID")
  if not alive(ped) then return end
  local vehicle = current(ped)
  if not alive(vehicle) or not n("PED::IS_PED_IN_ANY_VEHICLE", ped, false, false, false) then return end
  return ped, vehicle
end

-- A vehicle the player takes over might have been hit in a previous wave.
-- Restore only our own engine damage, never the body or a pre-existing wreck.
local function takeOver(own)
  local saved = affected[own]
  if not saved then return end
  affected[own] = nil
  if vh.model_key(own) == saved.model and n("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", own) <= 0 then
    n("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", own, saved.hp)
    n("VEHICLE::SET_VEHICLE_ENGINE_ON", own, true, true, false)
  end
end

local function enginePosition(v, bike)
  local index = n("ENTITY::GET_ENTITY_BONE_INDEX_BY_NAME", v, engineBone)
  if index > 0 and index < 65535 then
    local p = n("ENTITY::GET_WORLD_POSITION_OF_ENTITY_BONE", v, index)
    local c = n("ENTITY::GET_ENTITY_COORDS", v, false)
    local d2 = (p.x-c.x)^2 + (p.y-c.y)^2 + (p.z-c.z)^2
    if d2 < 36 and (p.x ~= 0 or p.y ~= 0 or p.z ~= 0) then return p end
  end
  return n("ENTITY::GET_OFFSET_FROM_ENTITY_IN_WORLD_COORDS", v,
    {x=0, y=bike and 0.05 or 1.35, z=bike and 0.1 or 0.32})
end

local function hit(v, ped, own)
  if not v or v == own or not alive(v) or not n("ENTITY::IS_ENTITY_A_VEHICLE", v) then return false end
  local model = vh.model_key(v)
  if not model or model == 0 then return false end
  if affected[v] then
    if affected[v].model == model then return false end
    affected[v] = nil
  end
  local bike = n("_UNNAMED::IS_THIS_MODEL_A_BIKE", model)
  if bike then
    if n("_UNNAMED::IS_THIS_MODEL_A_BICYCLE", model) then return false end
  elseif not n("VEHICLE::IS_THIS_MODEL_A_CAR", model) then
    if not n("VEHICLE::IS_THIS_MODEL_A_QUADBIKE", model) then return false end
    bike = true -- fallback engine position is under the rider
  end
  local hp = n("VEHICLE::GET_VEHICLE_ENGINE_HEALTH", v)
  if not (hp > 0) then return false end
  local pos = enginePosition(v, bike)
  -- Recheck after scanning, including passenger seats. Never queue a delayed explosion.
  if current(ped) ~= own or n("PED::IS_PED_IN_VEHICLE", ped, v, false, false, false) then return false end
  affected[v] = {model=model, hp=hp}
  n("VEHICLE::SET_VEHICLE_ENGINE_ON", v, false, true, false)
  n("VEHICLE::SET_VEHICLE_ENGINE_HEALTH", v, 0.0)
  n("FIRE::ADD_EXPLOSION", pos, ENGINE_TAG, 1.0, true, false, 0.0)
  return true
end

function traffic.stop()
  pass, repeating, nextPass = nil, false, 0
end
traffic.stop()

function traffic.beginHold()
  if not player() then return false end
  traffic.stop()
  repeating = true
  return true
end

local function snapshot()
  local cars, why = vh.world("vehicle")
  if not cars then
    nextPass = vh.ticks()+1000
    vh.log("Gold Lap: vehicle list unavailable / " .. tostring(why))
    return false
  end
  -- A driver may expose a vehicle missing from the vehicle pool's script handles.
  pass = {cars=cars, people=vh.world("ped") or {}, i=1, count=0}
  return true
end

function traffic.press(continuous)
  if repeating then
    traffic.stop()
    return vh.notify(tr("Gold Lap · Off","Gold Lap · Выключено"))
  end
  if pass then return end
  local ped, own = player()
  if not ped then
    local state = vh.game_state()
    if continuous and state and state.free then
      repeating = true
      return vh.notify(tr("Gold Lap · Active once seated","Gold Lap · Включится в транспорте"))
    end
    return vh.notify(tr("Get in a car or ride a bike or ATV","Сядь в машину, на мотоцикл или квадроцикл"))
  end
  takeOver(own)
  repeating = continuous
  if not snapshot() then
    return vh.notify(repeating and tr("Waiting for traffic","Ожидание транспорта") or tr("Traffic is loading. Try again","Транспорт загружается. Попробуй ещё раз"))
  end
  if repeating then vh.notify(tr("Gold Lap · On","Gold Lap · Включено")) end
end

local function processEntry(ped, own, i, nc)
  local v = pass.cars[i]
  if i > nc then
    local person = pass.people[i-nc]
    if person ~= ped and alive(person) then v = current(person) end
  end
  return hit(v, ped, own)
end

function traffic.tick()
  if not (pass or repeating or next(affected)) then return end
  local ped, own = player()
  if not ped then
    pass = nil
    return false
  end
  takeOver(own)
  if not pass then
    if not repeating or vh.ticks() < nextPass then return end
    if not snapshot() then return end
  end
  local blasts = 0
  local nc = #pass.cars
  for _ = 1, MAX_CHECKS do
    if pass.i > nc + #pass.people then
      if not repeating then vh.notify(tr("Gold Lap · Engines disabled · ","Gold Lap · Взрывов · ") .. pass.count) end
      pass, nextPass = nil, vh.ticks() + 300
      return
    end
    local ok, result = pcall(processEntry, ped, own, pass.i, nc)
    pass.i = pass.i+1
    if not ok then
      if not pass.warned then vh.log("Gold Lap: skipped entry / " .. tostring(result)) end
      pass.warned = true
    elseif result then
      pass.count, blasts = pass.count+1, blasts+1
      if blasts >= MAX_BLASTS then return end
    end
  end
end

function traffic.prune()
  if not next(affected) then return end
  local state = vh.game_state()
  if not state or not state.free then return end
  for v, saved in pairs(affected) do
    if not n("ENTITY::DOES_ENTITY_EXIST", v) or vh.model_key(v) ~= saved.model then affected[v] = nil end
  end
end
return traffic
