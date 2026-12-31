-- Input and feedback only. GoldLapTimer.asi owns the game clocks.
local tr = require("language").text
local timer = {}
local trigger, paused, deadline, nextBeat
local held, overlap, ignore

function timer.setEngineCombo(t, b)
  -- Existing installations may already have LT+A assigned to engines.
  trigger = (t == "lt" and b == "a") and "rt" or "lt"
end

function timer.combo() return trigger:upper() .. "+A" end

local function send(command)
  deadline = vh.ticks() + 1500
  if not vh.emit("goldlap.timer." .. command, true) then deadline=0 end
end

function timer.resume() send("resume") end

vh.on("goldlap.timer.state", function(_, state)
  deadline = nil
  paused = state == "paused"
  if paused then
    nextBeat = vh.ticks()+20000
    vh.notify(tr("Timers paused", "Таймеры на паузе") .. " · " .. timer.combo())
  elseif state == "running" then
    vh.notify(tr("Timers resumed", "Таймеры запущены"))
  elseif state == "auto" then
    vh.notify(tr("Timers resumed automatically", "Таймеры запущены автоматически"))
  elseif state == "busy" then
    vh.notify(tr("Try again when you have control", "Повтори, когда вернётся управление"))
  elseif state == "unsupported" then
    vh.notify(tr("Timer requires GTA VI 1.0.2.1 and ViceHook", "Для паузы нужны GTA VI 1.0.2.1 и ViceHook"))
  elseif state == "conflict" then
    vh.notify(tr("Timer busy or modified · Check other timer mods", "Таймер занят или изменён · Проверь другие моды таймера"))
  elseif state == "read_error" then
    vh.notify(tr("Cannot read timer · Try again", "Не удалось прочитать таймер · Повтори попытку"))
  else
    vh.notify(tr("Timer control unavailable · Check ViceHook.log","Пауза недоступна · Проверь ViceHook.log"))
  end
end)

vh.on_unload(function()
  if paused or deadline then vh.emit("goldlap.timer.resume", true) end
end)

function timer.frame(p, blocked)
  if deadline and vh.ticks() >= deadline then
    deadline = nil
    vh.notify(tr("No reply from GoldLapTimer.asi","Нет ответа от GoldLapTimer.asi"))
  end
  if paused and vh.ticks() >= nextBeat then
    vh.emit("goldlap.timer.alive", true)
    nextBeat = vh.ticks()+20000
  end
  if blocked then
    ignore = true
    return false
  end
  if paused then
    local label = tr("TIMER PAUSED","ТАЙМЕР НА ПАУЗЕ") .. "  ·  " .. timer.combo()
    local width = (vh.text_width(label,0.019,1) or 0.18)+0.026
    vh.draw.rect(0.5-width/2,0.044,width,0.039,0x101419DE)
    vh.draw.text(label,0.5,0.052,0.019,0xFFD05CFF,1,1)
  end
  if not p or not p.a or (p.lt < 0.4 and p.rt < 0.4) then
    held, overlap, ignore = false, false, false
    return false
  end
  local down = p[trigger] >= (held and 0.4 or 0.55)
  if down then
    if p.rt >= 0.4 and p.lt >= 0.4 then overlap=true end
    if not held and not ignore then
      local state = vh.game_state()
      if paused or (state and state.free) then send("toggle") else ignore=true end
    end
  end
  held = down
  if not down and not overlap then return false end
  -- Ignore a partly released LT+RT+A until A or both triggers are released.
  if not ignore then vh.block_pad("a") end
  return true
end
return timer
