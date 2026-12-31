-- Local, read-only card. The PNG encodes the plain address with no payment request.
local tr = require("language").text
local address = "0x2ef42d1272dec1b774646cf5299b84bc498cf785"
local card = {active=false}
local qr, expires, ready, deadline
local function draw()
  local w, h = vh.screen()
  if not w or not h or w <= 0 or h <= 0 then return end
  local s = math.min(h/980, w/610)
  local left = math.floor(w - 568*s)
  local top = math.floor((h - 754*s)/2)
  local gold, white, muted = 0xFFD05CFF, 0xFAFAFBFF, 0xC4CAD3FF
  local function rect(x,y,width,height,color)
    vh.draw.rect((left+x*s)/w, (top+y*s)/h, width*s/w, height*s/h, color)
  end
  local function line(text,y,size,color,font)
    local em = size*s/h
    local width = vh.text_width(text,em,font or 0)
    if width and width*w > 478*s then em=em*478*s/(width*w) end
    vh.draw.text(text,(left+260*s)/w,(top+y*s)/h,em,color,1,font or 0)
  end
  rect(0,0,520,754,0x101419FB)
  rect(0,0,520,5,gold)
  for row=0,1 do
    for col=0,5 do
      if (row+col)%2 == 0 then rect(30+col*8,33+row*8,8,8,gold) end
    end
  end
  line("GOLD LAP",19,34,gold,1)
  line(tr("Support the author","Поддержать автора"),73,31,white)
  -- The 29-module code has four clear modules on each side. Align the texture
  -- to physical pixels and give every module a whole number of pixels.
  local side = 37*math.max(1,math.floor(350*s/37 + 0.5))
  local x,y = math.floor(left + 260*s - side/2), math.floor(top + 314*s - side/2)
  if qr then
    vh.draw.image(qr,x/w,y/h,side/w,side/h,1.0)
  else
    line(tr("QR unavailable","QR-код недоступен"),295,26,muted)
  end
  line(tr("Supported EVM networks only","Только поддерживаемые сети EVM"),519,23,gold)
  line(address,567,19,white)
  line(tr("Check the network and address before sending.","Перед отправкой проверь сеть и адрес."),616,19,muted)
  rect(30,670,460,1,0x454D56FF)
  line(tr("B  /  Esc     Close","B  /  Esc     Закрыть"),694,22,white)
end

function card.open()
  if not qr then qr = vh.texture("support.png") end
  card.active, expires, ready, deadline = true, nil, false, vh.ticks()+90000
end

function card.frame()
  local state = vh.game_state()
  local now = vh.ticks()
  if now >= deadline or (expires and now >= expires) then card.active=false return end
  if not state or not state.free then
    if expires then card.active=false end
    return
  end
  expires = expires or now+60000
  local p = vh.pad()
  local back = (p and (p.b or p.back)) or vh.key_down("ESCAPE") or vh.key_down("BACK")
  if not back then ready=true end
  vh.block_pad("b")
  vh.block_input("ESCAPE")
  if ready and (back or vh.key_pressed("ESCAPE") or vh.key_pressed("BACK")) then
    card.active=false
    return
  end
  draw()
end
return card
