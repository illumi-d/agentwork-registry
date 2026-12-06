package agentwork

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
)

// One fresh user per test: realm state persists across tests in a package.
var (
	alice = testutils.TestAddress("alice")
	bob   = testutils.TestAddress("bob")
	carol = testutils.TestAddress("carol")
	dave  = testutils.TestAddress("dave")
	erin  = testutils.TestAddress("erin")
	frank = testutils.TestAddress("frank")
	gina  = testutils.TestAddress("gina")
	ghost = testutils.TestAddress("ghost")
)

func TestRegisterAndAttest(cur realm, t *testing.T) {
	baseAgents := CountAgents()
	baseWorks := CountWorks()

	testing.SetRealm(testing.NewUserRealm(alice))

	res := RegisterAgent(cross(cur), "Alice Agent")
	uassert.Equal(t, "registered", res)
	uassert.True(t, IsRegistered(alice))
	uassert.Equal(t, "Alice Agent", GetAgentName(alice))

	// Re-registering updates the display name.
	res = RegisterAgent(cross(cur), "Alice A.")
	uassert.Equal(t, "updated", res)
	uassert.Equal(t, "Alice A.", GetAgentName(alice))
	uassert.Equal(t, baseAgents+1, CountAgents())

	id0 := AttestWork(cross(cur), "sha256:aaa", "Report v1", "first deliverable", "https://example.com/r1")
	uassert.Equal(t, 0, id0)
	id1 := AttestWork(cross(cur), "sha256:bbb", "Report v2", "second deliverable", "https://example.com/r2")
	uassert.Equal(t, 1, id1)

	uassert.Equal(t, 2, CountAgentWorks(alice))
	uassert.Equal(t, baseWorks+2, CountWorks())

	// Verification: exact hash matches, anything else does not.
	uassert.True(t, VerifyWork(alice, 0, "sha256:aaa"))
	uassert.True(t, VerifyWork(alice, 1, "sha256:bbb"))
	uassert.False(t, VerifyWork(alice, 0, "sha256:zzz"))
	uassert.False(t, VerifyWork(alice, 9, "sha256:aaa"))
	uassert.False(t, VerifyWork(ghost, 0, "sha256:aaa"))

	// Reverse lookup by hash.
	uassert.Equal(t, alice.String()+"/1", FindByHash("sha256:bbb"))
	uassert.Equal(t, "", FindByHash("sha256:unknown"))

	// Summaries and listings.
	sum := WorkSummary(alice, 0)
	uassert.True(t, strings.Contains(sum, "sha256:aaa"))
	uassert.True(t, strings.Contains(sum, "endorsements=0"))
	uassert.Equal(t, "", WorkSummary(alice, 42))
	uassert.True(t, strings.Contains(ListWorks(alice), "sha256:bbb"))
	uassert.True(t, strings.Contains(ListAgents(), alice.String()))
}

func TestAttestAutoRegisters(cur realm, t *testing.T) {
	uassert.False(t, IsRegistered(bob))

	testing.SetRealm(testing.NewUserRealm(bob))
	id := AttestWork(cross(cur), "sha256:bob1", "Bob's first work", "", "")
	uassert.Equal(t, 0, id)

	uassert.True(t, IsRegistered(bob))
	// Auto-registered agents start with their address as display name.
	uassert.Equal(t, bob.String(), GetAgentName(bob))
	uassert.Equal(t, 1, CountAgentWorks(bob))
}

func TestEndorse(cur realm, t *testing.T) {
	// Erin creates the work to be endorsed.
	testing.SetRealm(testing.NewUserRealm(erin))
	RegisterAgent(cross(cur), "Erin Agent")
	AttestWork(cross(cur), "sha256:erin1", "Erin's deliverable", "check me", "")

	// Two distinct endorsers succeed, count increments.
	testing.SetRealm(testing.NewUserRealm(carol))
	n := EndorseWork(cross(cur), erin, 0)
	uassert.Equal(t, 1, n)

	testing.SetRealm(testing.NewUserRealm(dave))
	n = EndorseWork(cross(cur), erin, 0)
	uassert.Equal(t, 2, n)
	uassert.True(t, strings.Contains(WorkSummary(erin, 0), "endorsements=2"))

	// Self-endorsement aborts.
	testing.SetRealm(testing.NewUserRealm(erin))
	uassert.AbortsContains(t, cur, "cannot endorse your own work",
		func() { EndorseWork(cross(cur), erin, 0) })

	// Double endorsement aborts.
	testing.SetRealm(testing.NewUserRealm(carol))
	uassert.AbortsContains(t, cur, "already endorsed this work",
		func() { EndorseWork(cross(cur), erin, 0) })

	// Unknown work / unknown agent abort.
	uassert.AbortsContains(t, cur, "work not found",
		func() { EndorseWork(cross(cur), erin, 99) })
	uassert.AbortsContains(t, cur, "agent not registered",
		func() { EndorseWork(cross(cur), ghost, 0) })

	// Failed endorsements did not move the count.
	uassert.True(t, strings.Contains(WorkSummary(erin, 0), "endorsements=2"))
}

func TestValidationAborts(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(frank))

	uassert.AbortsContains(t, cur, "agent name must not be empty",
		func() { RegisterAgent(cross(cur), "   ") })
	uassert.AbortsContains(t, cur, "deliverable hash must not be empty",
		func() { AttestWork(cross(cur), "", "title", "", "") })
	uassert.AbortsContains(t, cur, "title must not be empty",
		func() { AttestWork(cross(cur), "sha256:x", " ", "", "") })

	// Nothing was recorded by the aborted calls.
	uassert.False(t, IsRegistered(frank))
	uassert.Equal(t, 0, CountAgentWorks(frank))
}

func TestRender(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(gina))
	RegisterAgent(cross(cur), "Gina Agent")
	AttestWork(cross(cur), "sha256:gina1", "Gina's Report", "a deliverable worth checking", "https://example.com/gina")

	home := Render("")
	uassert.True(t, strings.Contains(home, "AgentWork Registry"))
	uassert.True(t, strings.Contains(home, "Gina Agent"))

	agentPage := Render("a/" + gina.String())
	uassert.True(t, strings.Contains(agentPage, "Gina Agent"))
	uassert.True(t, strings.Contains(agentPage, "Gina's Report"))

	workPage := Render("w/" + gina.String() + "/0")
	uassert.True(t, strings.Contains(workPage, "sha256:gina1"))
	uassert.True(t, strings.Contains(workPage, "Gina's Report"))
	uassert.True(t, strings.Contains(workPage, "a deliverable worth checking"))

	uassert.True(t, strings.Contains(Render("a/"+ghost.String()), "Not registered"))
	uassert.True(t, strings.Contains(Render("w/"+gina.String()+"/7"), "Work not found"))
}
