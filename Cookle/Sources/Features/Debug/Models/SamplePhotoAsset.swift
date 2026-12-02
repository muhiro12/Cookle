extension SamplePhotoAsset {
    var fallbackSystemImageName: String {
        switch self {
        case .spaghettiCarbonara1:
            "frying.pan"
        case .spaghettiCarbonara2:
            "oval.portrait"
        case .beefStew1:
            "fork.knife"
        case .beefStew2:
            "wineglass"
        case .chickenStirFry1:
            "bird"
        case .chickenStirFry2:
            "tree"
        case .vegetableSoup1:
            "cup.and.saucer"
        case .vegetableSoup2:
            "carrot"
        case .pancakes1:
            "birthday.cake"
        case .pancakes2:
            "mug"
        }
    }
}
