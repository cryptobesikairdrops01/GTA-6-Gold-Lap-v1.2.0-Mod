-- Keep the original section and folder names so custom controls survive upgrades.
local russian = vh.config.get("EnginePop", "Language", "en"):lower() == "ru"
return function(en, ru)
  if russian then return ru end
  return en
end
