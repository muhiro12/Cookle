@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

/// Pins the invariants that make schema selection explicit rather than positional.
///
/// `ModelContainerFactory` opens every container with
/// `CookleMigrationPlan.currentSchema`, not with `schemas[0]`. That is only
/// meaningful while the plan's own history stays consistent: the moment a second
/// schema is added, an unordered list, a missing stage, or a `currentSchema` that
/// is not the newest entry would each send shipped installs down a migration
/// SwiftData cannot perform.
///
/// The historical store shapes and current schema each have a defined upgrade path.
struct CookleMigrationPlanTests {
    @Test
    func current_schema_is_the_newest_recorded_version() {
        #expect(Self.recordedVersions.contains(Self.currentVersion))
        #expect(Self.recordedVersions.max() == Self.currentVersion)
    }

    @Test
    func recorded_history_is_ordered_oldest_first_without_duplicates() {
        #expect(Self.recordedVersions == Self.recordedVersions.sorted())
        #expect(Set(Self.recordedVersions).count == Self.recordedVersions.count)
    }

    @Test
    func every_adjacent_pair_of_schemas_has_a_migration_stage() {
        // Direct upgrades must traverse every intermediate step.
        #expect(CookleMigrationPlan.stages.count == Self.recordedVersions.count - 1)
    }

    @Test
    func migration_destination_uses_the_public_model_types() {
        // Historical models share the same entity names, so compare Swift types.
        let models: [any PersistentModel.Type] = [
            Diary.self, DiaryObject.self, Photo.self, PhotoObject.self,
            Recipe.self, Category.self, Ingredient.self, IngredientObject.self
        ]
        let destination = CookleMigrationPlan.currentSchema
        #expect(ObjectIdentifier(destination) == ObjectIdentifier(CurrentCookleSchema.self))
        #expect(destination.models.count == models.count)
        #expect(Set(destination.models.map(ObjectIdentifier.init)) == Set(models.map(ObjectIdentifier.init)))
    }
}

private extension CookleMigrationPlanTests {
    static var currentVersion: Schema.Version {
        CookleMigrationPlan.currentSchema.versionIdentifier
    }

    static var recordedVersions: [Schema.Version] {
        var versions = [Schema.Version]()
        for schema in CookleMigrationPlan.schemas {
            versions.append(schema.versionIdentifier)
        }
        return versions
    }
}
