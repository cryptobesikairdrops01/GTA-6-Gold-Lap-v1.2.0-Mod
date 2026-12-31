-- Keep the original section and folder names so custom controls survive upgrades.
-- All modules share this table. Changing the language must not reload the
-- timer script, which would resume a paused challenge.
local language = {code = vh.config.get("EnginePop", "Language", "en"):lower()}
function language.text(en, ru)
  if language.code == "ru" then return ru end
  return en
end
return language
