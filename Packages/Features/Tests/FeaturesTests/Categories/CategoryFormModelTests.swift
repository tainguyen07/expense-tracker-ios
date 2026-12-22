import Domain
import Testing

@testable import Features

@MainActor
struct CategoryFormModelTests {
    @Test func savesWhatWasChosen() async throws {
        let server = StubCategories()
        let model = CategoryFormModel(categories: server)
        model.name = " Coffee "
        model.icon = .cup
        model.tint = .brown

        let saved = try #require(await model.save())

        #expect(server.saved == [saved])
        #expect(saved.name == "Coffee")
        #expect(saved.icon == .cup)
        #expect(saved.tint == .brown)
    }

    @Test func editingKeepsTheIDSoTheExpensesFollow() async throws {
        let pets = try CustomCategory.stub("Pets").category
        let model = CategoryFormModel(editing: pets, categories: StubCategories())
        #expect(model.name == "Pets")
        #expect(model.icon == pets.icon)
        #expect(model.tint == pets.tint)

        model.name = "Cats"

        #expect(try #require(await model.save()).id == pets.id)
    }

    @Test(arguments: [
        ("  ", CategoryFormModel.NameProblem.missing),
        (String(repeating: "a", count: 31), .tooLong),
    ])
    func refusesABadNameUntilItIsChanged(name: String, problem: CategoryFormModel.NameProblem) async {
        let server = StubCategories()
        let model = CategoryFormModel(categories: server)
        model.name = name

        #expect(await model.save() == nil)
        #expect(model.nameProblem == problem)
        #expect(server.saved.isEmpty)

        model.name = name
        #expect(model.nameProblem == problem)
        model.name = "Coffee"
        #expect(model.nameProblem == nil)
    }

    @Test func knowsWhetherAnythingWasChanged() throws {
        let pets = try CustomCategory.stub("Pets").category
        for model in [
            CategoryFormModel(categories: StubCategories()),
            CategoryFormModel(editing: pets, categories: StubCategories()),
        ] {
            let (name, icon, tint) = (model.name, model.icon, model.tint)
            #expect(!model.hasChanges)

            model.name += "x"
            #expect(model.hasChanges)
            model.name = name
            model.icon = .bolt
            #expect(model.hasChanges)
            model.icon = icon
            model.tint = .green
            #expect(model.hasChanges)
            model.tint = tint
            #expect(!model.hasChanges)
        }
    }

    @Test func tellsWhenTheNameIsTaken() async {
        let model = CategoryFormModel(categories: StubCategories(problem: .nameTaken))
        model.name = "Food"

        #expect(await model.save() == nil)

        #expect(model.nameProblem == .taken)
        #expect(model.failure == nil)
    }

    @Test func sendsOneRequestWhenSaveIsTappedTwice() async {
        let server = StubCategories()
        let model = CategoryFormModel(categories: server)
        model.name = "Coffee"

        async let first = model.save()
        async let second = model.save()
        _ = await (first, second)

        #expect(server.saved.count == 1)
    }

    @Test func aFailedSaveKeepsTheInputAndTheID() async throws {
        let server = StubCategories(problem: .server(.serverUnreachable))
        let model = CategoryFormModel(categories: server)
        model.name = "Coffee"

        #expect(await model.save() == nil)
        #expect(model.failure == .serverUnreachable)
        #expect(model.name == "Coffee")

        server.problem = nil
        _ = try #require(await model.save())
        #expect(model.failure == nil)
        #expect(Set(server.saved.map(\.id)).count == 1)
    }
}
