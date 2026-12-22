extends RefCounted
## One shared display language. Gameplay identifiers and save keys stay invariant.
const CATALOG=preload("res://localization_catalog.gd")
static var language: String=default_language(OS.get_locale())

static func default_language(locale: String) -> String:
 return "ko" if locale.to_lower().begins_with("ko") else "en"

static func set_language(code: String):
 language=code if code in ["ko","en"] else default_language(OS.get_locale())
 TranslationServer.set_locale(language)

static func t(key: String) -> String:
 return CATALOG.KO.get(key,key) if language=="ko" else key

static func upper(key: String) -> String:
 return t(key).to_upper()

static func font() -> Font:
 return preload("res://assets/fonts/NotoSansCJKkr-UI.otf")
