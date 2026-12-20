// Spec tests and property tests for docs/specs/ratelimit.md.
// The Dafny proof (proofs/ratelimit/RateLimit.dfy) covers a model of the
// decision logic; these tests check the same clauses against the real Go code.
package api_test

import (
	"math/rand"
	"strconv"
	"testing"
	"time"

	"github.com/MereWhiplash/engram-cogitator/internal/api"
)

var t0 = time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)

func at(d time.Duration) time.Time { return t0.Add(d) }

// ratelimit#S1 example: rate 2, window 10s, requests at 0s, 1s, 2s.
func TestRateLimitSpec_S1Example(t *testing.T) {
	rl := api.NewRateLimiterForTest(2, 10*time.Second)
	defer rl.Stop()
	want := []bool{true, true, false}
	for i, d := range []time.Duration{0, time.Second, 2 * time.Second} {
		if got := rl.AllowAt("ip", at(d)); got != want[i] {
			t.Fatalf("request %d at %v: got %v, want %v", i, d, got, want[i])
		}
	}
}

// ratelimit#S2 example: allows at 0s and 1s, then a request at 11.5s.
func TestRateLimitSpec_S2Example(t *testing.T) {
	rl := api.NewRateLimiterForTest(2, 10*time.Second)
	defer rl.Stop()
	rl.AllowAt("ip", at(0))
	rl.AllowAt("ip", at(time.Second))
	if !rl.AllowAt("ip", at(11500*time.Millisecond)) {
		t.Fatal("request more than one window after the last allow was denied")
	}
}

// ratelimit#S3: rate below 1 is clamped to 1.
func TestRateLimitSpec_S3ClampsRate(t *testing.T) {
	for _, rate := range []int{0, -3} {
		rl := api.NewRateLimiter(rate, 10*time.Second)
		if !rl.AllowAt("ip", at(0)) {
			t.Fatalf("rate %d: first request denied", rate)
		}
		if rl.AllowAt("ip", at(time.Second)) {
			t.Fatalf("rate %d: second request in window allowed (rate not clamped to 1)", rate)
		}
		rl.Stop()
	}
}

// Property test for S1 and S2 over random per-IP traces.
func TestRateLimitProperties(t *testing.T) {
	rng := rand.New(rand.NewSource(20261220))
	for trace := 0; trace < 3000; trace++ {
		rate := 1 + rng.Intn(5)
		window := time.Duration(1+rng.Intn(20)) * time.Millisecond
		rl := api.NewRateLimiterForTest(rate, window)

		now := time.Duration(0)
		var allowed []time.Duration
		for req := 0; req < 40; req++ {
			// Mostly small steps, sometimes exactly one window, sometimes a long gap.
			switch rng.Intn(10) {
			case 0:
				now += window
			case 1:
				now += window + time.Duration(1+rng.Intn(int(window)))
			default:
				now += time.Duration(rng.Intn(int(window)/3 + 1))
			}

			quiet := len(allowed) == 0 || now-allowed[len(allowed)-1] > window
			ok := rl.AllowAt("ip", at(now))
			if quiet && !ok { // S2
				t.Fatalf("trace %d (rate %d, window %v): denied at %v after quiet window; allowed so far %v",
					trace, rate, window, now, allowed)
			}
			if ok {
				allowed = append(allowed, now)
			}
		}
		// S1: any closed span of length window starting at an allowed time.
		for i, start := range allowed {
			n := 0
			for _, a := range allowed[i:] {
				if a <= start+window {
					n++
				}
			}
			if n > rate {
				t.Fatalf("trace %d (rate %d, window %v): %d allowed in [%v, %v]: %v",
					trace, rate, window, n, start, start+window, allowed)
			}
		}
		rl.Stop()
	}
}

// checkTrace runs one per-IP trace (request offsets, non-decreasing) and
// reports the first S1 or S2 violation, or "" if the clauses hold.
func checkTrace(rl *api.RateLimiter, ip string, rate int, window time.Duration, times []time.Duration) string {
	var allowed []time.Duration
	for _, now := range times {
		quiet := len(allowed) == 0 || now-allowed[len(allowed)-1] > window
		ok := rl.AllowAt(ip, at(now))
		if quiet && !ok {
			return "S2: denied at " + now.String() + " after a quiet window"
		}
		if ok {
			allowed = append(allowed, now)
		}
	}
	for i, start := range allowed {
		n := 0
		for _, a := range allowed[i:] {
			if a <= start+window {
				n++
			}
		}
		if n > rate {
			return "S1: " + strconv.Itoa(n) + " allowed in [" + start.String() + ", " + (start + window).String() + "]"
		}
	}
	return ""
}

// Bounded exhaustive check of S1 and S2 against the real code: every trace of
// up to maxLen requests whose gaps are 0..window+1 units, for rates 1..3.
// A gap above window+1 behaves like window+1, so within these bounds every
// distinct behaviour is covered. Complements the Dafny proof, which covers all
// inputs but only for the model.
func TestRateLimitBoundedExhaustive(t *testing.T) {
	const unit = time.Millisecond
	const windowUnits = 3
	const maxLen = 7
	window := windowUnits * unit
	gaps := windowUnits + 2 // 0..window+1

	for rate := 1; rate <= 3; rate++ {
		rl := api.NewRateLimiterForTest(rate, window)
		total := 1
		for i := 0; i < maxLen; i++ {
			total *= gaps
		}
		for code := 0; code < total; code++ {
			times := make([]time.Duration, maxLen)
			now, c := time.Duration(0), code
			for i := range times {
				now += time.Duration(c%gaps) * unit
				c /= gaps
				times[i] = now
			}
			// Every prefix is checked too, since S1/S2 are checked per request.
			if msg := checkTrace(rl, strconv.Itoa(code), rate, window, times); msg != "" {
				rl.Stop()
				t.Fatalf("rate %d, window %v, trace %v: %s", rate, window, times, msg)
			}
		}
		rl.Stop()
	}
}
