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
    func the_current_schema_includes_recipe_reading_history() {
        // `ModelContainerFactory` builds `Schema(versionedSchema:)` from
        // `currentSchema`; this pins that the resulting schema is the current
        // one rather than whatever happens to sit first in the array.
        let selected = Schema(versionedSchema: CookleMigrationPlan.currentSchema)
        let current = Schema(versionedSchema: CookleSchemaV2.self)
        #expect(selected.version == current.version)
        #expect(selected.entities.map(\.name).sorted() == current.entities.map(\.name).sorted())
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
