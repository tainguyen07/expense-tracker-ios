import Domain
import Testing

@testable import Features

@MainActor
struct CategoriesModelTests {
    private let coffee: CustomCategory
    private let pets: CustomCategory

    init() throws {
        coffee = try .stub("Coffee")
        pets = try .stub("Pets", expenseCount: 3)
    }

    @Test func aFailedLoadCanBeTriedAgain() async {
        let server = StubCategories(coffee, pets, problem: .server(.serverUnreachable))
        let model = CategoriesModel(categories: server)

        await model.load()

        #expect(model.custom == nil)
        #expect(model.failure == .loading(.serverUnreachable))

        server.problem = nil
        await model.retry()

        #expect(model.custom == [coffee, pets])
        #expect(model.failure == nil)
    }

    @Test func aFailedReloadKeepsTheCategories() async {
        let server = StubCategories(coffee)
        let model = CategoriesModel(categories: server)
        await model.load()

        server.problem = .server(.serverUnreachable)
        await model.load()

        #expect(model.custom == [coffee])
        #expect(model.failure == .loading(.serverUnreachable))
    }

    @Test func removesADeletedCategory() async {
        let server = StubCategories(coffee, pets)
        let model = CategoriesModel(categories: server)
        await model.load()

        await model.delete(pets)

        #expect(model.custom == [coffee])
        #expect(server.categories == [coffee])
    }

    @Test func aFailedDeleteBringsTheCategoryBackAndCanBeTriedAgain() async {
        let server = StubCategories(coffee, pets)
        let model = CategoriesModel(categories: server)
        await model.load()

        server.problem = .server(.serverUnreachable)
        await model.delete(pets)

        #expect(model.custom == [coffee, pets])
        #expect(model.failure == .deleting(pets, .serverUnreachable))

        server.problem = nil
        await model.retry()

        #expect(model.custom == [coffee])
        #expect(model.failure == nil)
    }

    @Test func aFailedDeleteIsStillShownAfterALoad() async {
        let server = StubCategories(coffee, pets, problem: .server(.serverUnreachable))
        let model = CategoriesModel(categories: server)
        await model.delete(pets)

        await model.load()
        #expect(model.failure == .deleting(pets, .serverUnreachable))

        server.problem = nil
        await model.load()
        #expect(model.failure == .deleting(pets, .serverUnreachable))
        #expect(model.custom == [coffee, pets])
    }

    @Test(.timeLimit(.minutes(1))) func tellsWhileADeleteIsRunning() async {
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        let server = StubCategories(coffee, pets)
        server.holdNextDelete {
            arrive.finish()
            for await _ in released {}
        }
        let model = CategoriesModel(categories: server)
        #expect(!model.isDeleting)

        async let delete: Void = model.delete(pets)
        for await _ in arrived {}
        #expect(model.isDeleting)
        release.finish()
        await delete

        #expect(!model.isDeleting)
    }

    @Test(.timeLimit(.minutes(1))) func aCategoryExistsUntilTheServerHasDeletedIt() async throws {
        let pets = try CustomCategory.stub("Pets")
        let categories = StubCategories(pets)
        let model = CategoriesModel(categories: categories)
        #expect(model.existing == nil)
        await model.load()
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        categories.holdNextDelete {
            arrive.finish()
            for await _ in released {}
        }

        async let delete: Void = model.delete(pets)
        for await _ in arrived {}
        #expect(model.custom == [])
        #expect(model.existing == ExpenseCategory.builtIn + [pets.category])
        release.finish()
        await delete

        #expect(model.existing == ExpenseCategory.builtIn)
    }

    @Test func doesNotGiveAnExpenseCountThatMayBeOld() async {
        let server = StubCategories(pets)
        let model = CategoriesModel(categories: server)
        await model.load()
        #expect(model.expenseCount(in: pets) == 3)

        server.problem = .server(.serverUnreachable)
        await model.load()

        #expect(model.expenseCount(in: pets) == nil)
    }

    @Test func aDeletedCategoryStaysGoneWhenAnOldAnswerArrives() async {
        let server = StubCategories(coffee, pets)
        let model = CategoriesModel(categories: server)
        await model.load()
        await model.delete(pets)

        server.categories = [coffee, pets]
        await model.load()

        #expect(model.custom == [coffee])
    }

    @Test(.timeLimit(.minutes(1)), arguments: [nil, CategoryError.server(.serverUnreachable)])
    func ignoresAnOldAnswerThatArrivesLast(problem: CategoryError?) async {
        let (released, release) = AsyncStream.makeStream(of: Void.self)
        let (arrived, arrive) = AsyncStream.makeStream(of: Void.self)
        let server = StubCategories(coffee, problem: problem)
        server.holdNextList {
            arrive.finish()
            for await _ in released {}
        }
        let model = CategoriesModel(categories: server)

        async let first: Void = model.load()
        for await _ in arrived {}
        server.problem = nil
        server.categories = [coffee, pets]
        await model.load()
        release.finish()
        await first

        #expect(model.custom == [coffee, pets])
        #expect(model.failure == nil)
    }

    @Test func aCancelledLoadIsNotAFailure() async {
        let model = CategoriesModel(categories: StubCategories(problem: .server(.serverUnreachable)))

        let load = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            await model.load()
        }
        await load.value

        #expect(model.failure == nil)
    }

    @Test func offersTheChosenCategoryEvenWhenItIsNotLoaded() async {
        let server = StubCategories(coffee, pets, problem: .server(.serverUnreachable))
        let model = CategoriesModel(categories: server)
        await model.load()

        #expect(model.choices(including: .food) == ExpenseCategory.builtIn)
        #expect(model.choices(including: pets.category) == ExpenseCategory.builtIn + [pets.category])

        server.problem = nil
        await model.load()

        #expect(
            model.choices(including: pets.category)
                == ExpenseCategory.builtIn + [coffee.category, pets.category])
    }
}
