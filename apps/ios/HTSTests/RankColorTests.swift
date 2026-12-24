import HTSDesign
import HTSDomain
import SwiftUI
import Testing

@testable import HTS

/// Each rank has its own colour on the badge, grey at E to yellow at S (docs/decisions/0047).
@Suite struct RankColorTests {
    @Test func eachRankHasItsToken() {
        #expect(RankID.e.color == Color.hts.rankE)
        #expect(RankID.d.color == Color.hts.rankD)
        #expect(RankID.c.color == Color.hts.rankC)
        #expect(RankID.b.color == Color.hts.rankB)
        #expect(RankID.a.color == Color.hts.rankA)
        #expect(RankID.s.color == Color.hts.rankS)
    }

    @Test func noTwoRanksShareAColour() {
        #expect(Set(RankID.allCases.map(\.color)).count == RankID.allCases.count)
    }
}
