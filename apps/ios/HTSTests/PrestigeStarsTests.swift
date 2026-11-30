import Testing

@testable import HTS

@Suite struct PrestigeStarsTests {
    /// One star per lap up to three; from the fourth, a star and the number (spec 2026-11-30).
    @Test(arguments: [(0, 0, nil), (1, 1, nil), (3, 3, nil), (4, 1, 4), (12, 1, 12)] as [(Int, Int, Int?)])
    func theLayoutFollowsTheCount(count: Int, stars: Int, number: Int?) {
        let layout = PrestigeStars.layout(count: count)
        #expect(layout?.stars ?? 0 == stars)
        #expect(layout?.number == number)
    }
}
