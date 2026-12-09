class_name Lang
extends RefCounted
## Language handling.
##
## 1. translations/strings.csv holds every text of the app (English + German).
##    Godot picks the language of the phone automatically.
## 2. Google Play can translate an app's Android "strings.xml" automatically
##    with Gemini (Play Console > Grow users > Translations > App strings).
##    The export plugin (addons/smileylog_strings) writes all English texts
##    into strings.xml on every Android export. At startup, load_android()
##    reads the translations that Google Play added for the phone's language
##    and gives them to Godot. Our own translations (e.g. German) win.

const CHOICES := [["auto", "Automatic"], ["en", "English"], ["de", "Deutsch"]]


## Android resource name for a text (stable, only letters/digits/underscore)
static func key_for(msgid: String) -> String:
	return "sl_" + msgid.md5_text().substr(0, 12)


static func apply(choice: String) -> void:
	if choice != "auto" and choice != "":
		TranslationServer.set_locale(choice)
		return
	TranslationServer.set_locale(OS.get_locale())
	if OS.has_feature("android"):
		load_android(OS.get_locale_language())


static func has_own_translation(lang: String) -> bool:
	return lang == "en" or lang in TranslationServer.get_loaded_locales()


## Reads the Google Play (Gemini) translations from the Android resources.
static func load_android(lang: String) -> void:
	if has_own_translation(lang):
		return
	var rt = Engine.get_singleton("AndroidRuntime") if Engine.has_singleton("AndroidRuntime") else null
	if rt == null:
		return
	var en: Translation = TranslationServer.get_translation_object("en")
	if en == null:
		return
	var activity = rt.getActivity()
	if activity == null:
		return
	var res = activity.getResources()
	var pkg: String = activity.getPackageName()
	var t := Translation.new()
	t.locale = lang
	for msgid in en.get_message_list():
		var id: int = res.getIdentifier(key_for(msgid), "string", pkg)
		if id == 0:
			continue
		var text: String = str(res.getString(id))
		if text != "" and text != msgid:
			t.add_message(msgid, text)
	if t.get_message_count() > 0:
		TranslationServer.add_translation(t)
		TranslationServer.set_locale(lang)


## XML for Android: <string name="sl_..." formatted="false">English text</string>
static func android_xml_entries(msgids: Array) -> String:
	var lines := []
	for m in msgids:
		var e: String = str(m).replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
		e = e.replace("\\", "\\\\").replace("'", "\\'").replace("\"", "\\\"").replace("\n", "\\n")
		if e.begins_with("@") or e.begins_with("?"):
			e = "\\" + e
		lines.append('    <string name="%s" formatted="false">%s</string>' % [key_for(str(m)), e])
	return "\n".join(lines)
