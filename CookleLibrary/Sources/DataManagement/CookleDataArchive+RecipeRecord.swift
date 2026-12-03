import Foundation
import SwiftData

public extension CookleDataArchive {
    /// Portable recipe content and reading history.
    struct RecipeRecord: Codable, Sendable {
        public let id: String
        public let name: String
        public let photos: [RecipePhotoRecord]
        public let servingSize: Int
        public let cookingTime: Int
        public let ingredients: [RecipeIngredientRecord]
        public let steps: [String]
        public let categoryIDs: [String]
        public let note: String
        public let createdTimestamp: Date
        public let modifiedTimestamp: Date
        public let viewCount: Int
        public let lastViewedTimestamp: Date
    }
}

public extension CookleDataArchive.RecipeRecord {
    /// Reads recipe data using the version declared by its enclosing document.
    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(String.self, forKey: .id)
        name = try values.decode(String.self, forKey: .name)
        photos = try values.decode([CookleDataArchive.RecipePhotoRecord].self, forKey: .photos)
        servingSize = try values.decode(Int.self, forKey: .servingSize)
        cookingTime = try values.decode(Int.self, forKey: .cookingTime)
        ingredients = try values.decode([CookleDataArchive.RecipeIngredientRecord].self, forKey: .ingredients)
        steps = try values.decode([String].self, forKey: .steps)
        categoryIDs = try values.decode([String].self, forKey: .categoryIDs)
        note = try values.decode(String.self, forKey: .note)
        createdTimestamp = try values.decode(Date.self, forKey: .createdTimestamp)
        modifiedTimestamp = try values.decode(Date.self, forKey: .modifiedTimestamp)
        if decoder.userInfo[.cookleSourceSchema] as? Schema.Version == CookleSchemaV1.versionIdentifier {
            viewCount = .zero
            lastViewedTimestamp = createdTimestamp
        } else {
            viewCount = try values.decode(Int.self, forKey: .viewCount)
            let timestamp = try values.decode(Date.self, forKey: .lastViewedTimestamp)
            lastViewedTimestamp = viewCount == .zero ? createdTimestamp : timestamp
            guard viewCount >= .zero else {
                throw DecodingError.dataCorruptedError(
                    forKey: .viewCount,
                    in: values,
                    debugDescription: "A recipe view count must be nonnegative."
                )
            }
        }
    }
}

extension CodingUserInfoKey {
    static var cookleSourceSchema: Self {
        guard let key = Self(rawValue: "cookleSourceSchema") else {
            preconditionFailure("Invalid Cookle source schema coding key.")
        }
        return key
    }
}
