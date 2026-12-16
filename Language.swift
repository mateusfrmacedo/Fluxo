import Foundation

func languageCode(_ preference: String) -> String {
    if ["en", "es", "pt"].contains(preference) { return preference }
    return Bundle.main.preferredLocalizations.first ?? "pt"
}

func tr(_ key: String) -> String {
    let preference = UserDefaults.standard.string(forKey: "appLanguage") ?? "system"
    let code = languageCode(preference)
    guard let path = Bundle.main.path(forResource:code,ofType:"lproj"),
          let bundle = Bundle(path:path) else { return key }
    return bundle.localizedString(forKey:key,value:key,table:nil)
}
