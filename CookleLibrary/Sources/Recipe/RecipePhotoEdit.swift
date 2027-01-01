/// Photo mutation intent shared by unvalidated input and validated recipe drafts.
enum RecipePhotoEdit: Sendable {
    case preserve
    case replace([PhotoData])

    var photos: [PhotoData] {
        switch self {
        case .preserve:
            []
        case .replace(let photos):
            photos
        }
    }

    var preservesExistingPhotos: Bool {
        switch self {
        case .preserve:
            true
        case .replace:
            false
        }
    }
}
