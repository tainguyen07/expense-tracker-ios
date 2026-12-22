import Testing

@testable import DataLayer

struct PlaceNameTests {
    @Test(arguments: [
        ("Bến Thành Market", "District 1", "Bến Thành Market, District 1"),
        ("Bến Thành Market", nil, "Bến Thành Market"),
        (nil, "District 1", "District 1"),
        ("District 1", "District 1", "District 1"),
        ("Park of District 1", "District 1", "Park of District 1"),
        (nil, nil, nil),
    ])
    func joinsTheSpotAndTheAreaOnce(spot: String?, area: String?, name: String?) {
        #expect(placeName(spot: spot, area: area, accuracy: 100) == name)
    }

    @Test(arguments: [101, 5_000, -1])
    func namesOnlyTheAreaWhenTheLocationIsApproximate(accuracy: Double) {
        #expect(placeName(spot: "Bến Thành Market", area: "District 1", accuracy: accuracy) == "District 1")
        #expect(placeName(spot: "Bến Thành Market", area: nil, accuracy: accuracy) == nil)
    }
}
