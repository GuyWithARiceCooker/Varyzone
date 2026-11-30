import Testing
@testable import Varyzone

@Test func entryExtractsHashtags() {
    let entry = Entry(title: "Teszt", body: "Naplo #munka es #projekt2026.")

    #expect(entry.hashtags == ["#munka", "#projekt2026"])
}

@Test func entryStartsWithEmptyContent() {
    let entry = Entry()

    #expect(entry.title.isEmpty)
    #expect(entry.body.isEmpty)
    #expect(entry.hashtags.isEmpty)
}
