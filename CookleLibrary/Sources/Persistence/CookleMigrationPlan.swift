import SwiftData

/// Ordered history of Cookle's persistent schemas.
public enum CookleMigrationPlan: SchemaMigrationPlan {
    /// Schema used by all current app and extension containers.
    public static var currentSchema: any VersionedSchema.Type {
        CookleSchemaV2.self
    }

    public static var schemas: [any VersionedSchema.Type] {
        [CookleSchemaV0.self, CookleSchemaV1.self, CookleSchemaV2.self]
    }

    public static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: CookleSchemaV0.self, toVersion: CookleSchemaV1.self),
            .custom(
                fromVersion: CookleSchemaV1.self,
                toVersion: CookleSchemaV2.self,
                willMigrate: nil
            ) { context in
                try context.enumerate(FetchDescriptor<Recipe>(), allowEscapingMutations: true) { recipe in
                    recipe.initializeUnviewedTimestamp()
                }
                try context.save()
            }
        ]
    }
}
