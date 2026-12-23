import SwiftData

/// Schema that owns the live model declarations and their public aliases.
public typealias CurrentCookleSchema = CookleSchemaV2

/// Ordered history of Cookle's persistent schemas.
public enum CookleMigrationPlan: SchemaMigrationPlan {
    /// Schema used by all current app and extension containers.
    public static var currentSchema: any VersionedSchema.Type {
        CurrentCookleSchema.self
    }

    public static var schemas: [any VersionedSchema.Type] {
        [CookleSchemaV0.self, CookleSchemaV1.self, CookleSchemaV2.self]
    }

    public static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: CookleSchemaV0.self, toVersion: CookleSchemaV1.self),
            .lightweight(fromVersion: CookleSchemaV1.self, toVersion: CookleSchemaV2.self)
        ]
    }
}
