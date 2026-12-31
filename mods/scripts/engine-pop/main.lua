-- Gold Lap / story mode. Persist preferences, never an active wave.
local traffic = require("traffic")
local language = require("language")
local tr = language.text
local support = require("support")
local timer = require("timer")
local section = "EnginePop"
local continuous = vh.config.get(section, "Continuous", false)
local action, capture, held, blocked
local default = "PAGEUP"
local padDefault = "RT+A"
local buttons = {"a","b","x","y","lb","rb","ls","rs","up","down","left","right"}
local trigger, button, padHeld, waitRelease
local nextTick = 0

local function bindPad(combo)
  local t, b = combo:lower():match("^([lr]t)%+(%a+)$")
  for _, name in ipairs(buttons) do
    if b == name then
      trigger, button = t, b
      timer.setEngineCombo(trigger, button)
      return
    end
  end
  trigger, button = "rt", "a"
  timer.setEngineCombo(trigger, button)
end
bindPad(vh.config.get(section, "Pad", padDefault))

local function stop()
  traffic.stop()
  padHeld = false
end

local function keyName(name)
  name = name:upper()
  if name == "PRIOR" then return default end
  if name:match("^[A-Z0-9]$") or name:match("^NUMPAD%d$") then return name end
  local f = tonumber(name:match("^F(%d%d?)$"))
  if f and f >= 1 and f <= 24 then return "F" .. f end
  local special = {PAGEUP=true, HOME=true, END=true, DELETE=true, MULTIPLY=true,
                   ADD=true, SUBTRACT=true, DECIMAL=true, DIVIDE=true, MBUTTON=true}
  if special[name] then return name end
end

local function summary()
  vh.notify((trigger .. "+" .. button):upper() .. tr(" · hold   /   ", " · удерживать   /   ") .. action ..
            (continuous and tr(" · toggle"," · вкл/выкл") or tr(" · one wave"," · одна волна")) ..
            "   /   " .. timer.combo() .. tr(" · timer"," · таймер"))
end

local function activate()
  if capture or held or padHeld or support.active then return end
  held = true
  traffic.press(continuous)
end

local function bind(key)
  if action then vh.hotkey(action, nil) end
  action, held = key, false
  vh.hotkey(action, activate)
end

local function save(name, value)
  local ok, why = vh.config.set(section, name, value)
  if not ok then
    vh.log("Gold Lap: config.ini / " .. tostring(why))
    vh.notify(tr("Could not save config.ini", "Не удалось записать config.ini"))
  end
  return ok
end

local function startCapture(padOnly)
  if capture or support.active then return end
  stop()
  capture = {after=vh.ticks()+250, padOnly=padOnly}
end

local function cancel()
  capture = nil
  vh.notify(tr("Binding cancelled", "Назначение отменено"))
end

local function capturePad(p)
  if not p then return end
  if p.back then return cancel() end
  local selected
  for _, name in ipairs(buttons) do
    if p[name] then selected = name break end
  end
  if p.lt < 0.25 and p.rt < 0.25 and not selected then capture.neutral = true end
  if not capture.neutral or not selected then return end
  local t = p.lt >= 0.55 and "lt" or p.rt >= 0.55 and "rt"
  if not t then return end
  local combo = (t .. "+" .. selected):upper()
  capture, waitRelease = nil, true
  if save("Pad", combo) then
    bindPad(combo)
    summary()
  end
end

-- Ignore the menu key that opened this dialog, and wait for gameplay to resume.
vh.on_frame(function()
  if blocked then
    if vh.key_down(blocked) then vh.block_input(blocked) else blocked = nil end
  end
  if held and not vh.key_down(action) then held = false end
  if not capture then return end
  local now = vh.ticks()
  if now < capture.after then return end
  local state = vh.game_state()
  if not state or not state.free then
    if capture.untilTime then cancel() end
    return
  end
  if not capture.untilTime then
    capture.untilTime = now + 10000
    vh.notify(capture.padOnly and tr("Release all, then hold a trigger and a button", "Отпусти кнопки, затем зажми LT или RT и кнопку") or
              tr("Press a key or a trigger and a button · Esc cancels", "Нажми клавишу или курок с кнопкой · Esc для отмены"))
  elseif now >= capture.untilTime then
    return cancel()
  end
  vh.block_input("keyboard")
  vh.block_input("pad")
  capturePad(vh.pad())
end)

vh.on_key(function(name, down)
  if not down or not capture or not capture.untilTime then return end
  name = name:upper()
  if name == "ESCAPE" or name == "BACK" then
    blocked = name
    return cancel()
  end
  if capture.padOnly or name:sub(1,2) == "0X" then return end
  local key = keyName(name)
  if not key then
    if name ~= "PAGEDOWN" and name ~= "NEXT" then vh.notify(tr("Use a letter, digit or function key", "Выбери букву, цифру или F-клавишу")) end
    return
  end
  capture, blocked = nil, key
  if save("Key", key) then
    bind(key)
    summary()
  end
  held = key == action -- do not activate from this press or its auto-repeat
end)

local refreshSettings = false
local function mode(on)
  stop()
  capture = nil
  if save("Continuous", on) then
    continuous = on
    refreshSettings = true
    summary()
  end
end

local function changeLanguage()
  local nextCode = tr("ru","en")
  if not save("Language", nextCode) then return end
  language.code = nextCode
  refreshSettings = true
  vh.notify(tr("Language · English","Язык · Русский"))
end

bind(keyName(vh.config.get(section, "Key", default)) or default)
vh.hotkey("PAGEDOWN", function() startCapture(false) end)
local tab, why = vh.settings_tab_add("Gold Lap")
local rows = {}
local function addRow(label, callback)
  local id, reason = vh.settings_row_add(tab, label, callback)
  if id then rows[#rows+1] = id
  else vh.log("Gold Lap: could not add " .. label .. " / " .. tostring(reason)) end
end
local function buildSettings()
  -- Labels are fixed when a row is added. Rebuild after input dispatch,
  -- keeping the same tab and respecting ViceHook's eight-row limit.
  for _,id in ipairs(rows) do vh.settings_row_remove(id) end
  rows = {}
  addRow("Language / Язык · " .. tr("English","Русский"), changeLanguage)
  addRow(tr("Support the author · QR","Поддержать автора · QR"), function()
    stop()
    capture = nil
    support.open()
  end)
  addRow(tr("Bind controller combo","Назначить на геймпаде"), function() startCapture(true) end)
  addRow(tr("Bind keyboard key","Назначить клавишу"), function() startCapture(false) end)
  local nextMode = continuous and tr("Keyboard · one wave","Клавиатура · одна волна")
                             or tr("Keyboard · toggle","Клавиатура · вкл/выкл")
  addRow(nextMode, function() mode(not continuous) end)
  addRow(tr("Show controls","Показать настройки"), summary)
  addRow(tr("Resume timers","Возобновить таймеры"), timer.resume)
  addRow(tr("Reset controls","Сбросить настройки"), function()
    if save("Pad", padDefault) then bindPad(padDefault) end
    if save("Key", default) then bind(default) end
    mode(false)
  end)
end
if tab then
  buildSettings()
else
  vh.log("Gold Lap: settings unavailable / " .. tostring(why) .. ". Press Page Down to rebind.")
end
-- ViceHook runs timers before frame handlers. Sample release before each batch
-- so releasing either control cancels even a batch due on this exact frame.
vh.on_frame(function()
  if refreshSettings and tab then
    refreshSettings = false
    buildSettings()
  end
  local p = vh.pad()
  local timerChord = timer.frame(p, support.active or capture ~= nil)
  if support.active then
    waitRelease = true
    support.frame()
    return
  end
  if capture then return end
  local down = not (timerChord and button == "a") and p and p[button] and p[trigger] >= (padHeld and 0.40 or 0.55)
  if not down then
    if padHeld then stop() end
    waitRelease = false
  elseif not waitRelease then
    if not padHeld then
      padHeld = traffic.beginHold()
      if padHeld then nextTick = 0 else waitRelease = true end
    end
    if padHeld then
      local state = vh.game_state()
      if not state or not state.free then
        stop()
        waitRelease = true
      else
        vh.block_pad(button) -- leave the trigger available for driving
      end
    end
  end
  local now = vh.ticks()
  if now >= nextTick then
    nextTick = now + 120
    if traffic.tick() == false and padHeld then
      stop()
      waitRelease = true
    end
  end
end)
vh.every(5000, traffic.prune)
vh.log("Gold Lap ready. Pad=" .. trigger .. "+" .. button .. ", key=" .. action .. ", timer=" .. timer.combo() .. ", continuous=" .. tostring(continuous))
