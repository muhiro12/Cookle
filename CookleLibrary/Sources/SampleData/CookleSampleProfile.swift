/// Datasets that can be loaded into an isolated fixture store.
public enum CookleSampleProfile: String, CaseIterable, Sendable {
    /// All current models with no records.
    case empty
    /// Five recipes and ten diary days, with optional photos.
    case ordinary
}
