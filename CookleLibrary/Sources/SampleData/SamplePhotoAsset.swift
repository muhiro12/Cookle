/// Stable identifiers for photos supplied by a fixture consumer.
public enum SamplePhotoAsset: CaseIterable, Sendable {
    case spaghettiCarbonara1
    case spaghettiCarbonara2
    case beefStew1
    case beefStew2
    case chickenStirFry1
    case chickenStirFry2
    case vegetableSoup1
    case vegetableSoup2
    case pancakes1
    case pancakes2

    /// The name used by the repository’s local capture photos.
    public var fileName: String {
        switch self {
        case .spaghettiCarbonara1:
            "SpaghettiCarbonara1.png"
        case .spaghettiCarbonara2:
            "SpaghettiCarbonara2.png"
        case .beefStew1:
            "BeefStew1.png"
        case .beefStew2:
            "BeefStew2.png"
        case .chickenStirFry1:
            "ChickenStirFry1.png"
        case .chickenStirFry2:
            "ChickenStirFry2.png"
        case .vegetableSoup1:
            "VegetableSoup1.png"
        case .vegetableSoup2:
            "VegetableSoup2.png"
        case .pancakes1:
            "Pancakes1.png"
        case .pancakes2:
            "Pancakes2.png"
        }
    }
}
