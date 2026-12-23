import ClerkStorage
import Testing

@Suite struct ContainerLocationTests {
    @Test func appGroupStartsWithTheTeamID() {
        #expect(ContainerLocation.appGroupID.hasPrefix("7MB49AX4CU."))
    }
}
