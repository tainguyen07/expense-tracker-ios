func placeName(spot: String?, area: String?, accuracy meters: Double) -> String? {
    guard let spot, (0...100).contains(meters) else { return area }
    guard let area, !spot.contains(area) else { return spot }
    return "\(spot), \(area)"
}
