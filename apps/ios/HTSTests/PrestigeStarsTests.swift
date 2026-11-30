import Testing

@testable import HTS

@Suite struct PrestigeStarsTests {
    /// One star per lap up to three; from the fourth, a star and the number (spec 2026-11-30).
    @Test(arguments: [(0, nil), (1, "★"), (3, "★★★"), (4, "★4"), (12, "★12")] as [(Int, String?)])
    func theStarsTextFollowsTheCount(count: Int, text: String?) {
        #expect(PrestigeStars.text(count: count) == text)
    }
}
