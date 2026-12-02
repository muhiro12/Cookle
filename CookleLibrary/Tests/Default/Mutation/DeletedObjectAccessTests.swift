@testable import CookleLibrary
import Foundation
import SwiftData
import Testing

@MainActor
struct DeletedObjectAccessTests: MutationRollbackTestSupport {
    @Test
    func deleting_an_already_deleted_recipe_is_a_no_op() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            let recipe = makeRecipe(context: context, name: "Curry")
            try context.save()

            _ = RecipeOperations.deleteWithOutcome(context: context, recipe: recipe)
            try context.save()

            _ = RecipeOperations.deleteWithOutcome(context: context, recipe: recipe)
            try context.save()

            let reopened = try makeContext(at: url)
            #expect(try reopened.fetch(.recipes(.all)).isEmpty)
        }
    }

    @Test
    func deleting_an_already_deleted_diary_is_a_no_op() throws {
        try withDiskStore { url in
            let context = try makeContext(at: url)
            let diary = Diary.create(
                context: context,
                content: .init(date: Self.day, objects: [], note: "Baked")
            )
            try context.save()

            _ = DiaryOperations.deleteWithOutcome(context: context, diary: diary)
            try context.save()
            _ = DiaryOperations.deleteWithOutcome(context: context, diary: diary)
            try context.save()

            let reopened = try makeContext(at: url)
            #expect(try reopened.fetch(.diaries(.all)).isEmpty)
        }
    }
}
