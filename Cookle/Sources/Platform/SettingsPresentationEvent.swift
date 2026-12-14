nonisolated enum SettingsPresentationEvent: String {
    case requested = "Settings presentation requested"
    case appeared = "Settings sheet appeared"
    case delayed = "Settings main actor resumed late"
    case closeActivated = "Settings close button activated"
    case dismissed = "Settings sheet dismissed"
}
