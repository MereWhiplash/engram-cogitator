package api

import "time"

// AllowAt exposes the clock-injected decision for property tests.
func (rl *RateLimiter) AllowAt(ip string, now time.Time) bool { return rl.allowAt(ip, now) }

// NewRateLimiterForTest builds a limiter without the wall-clock cleanup
// goroutine, so injected timestamps are not pruned mid-trace.
func NewRateLimiterForTest(rate int, window time.Duration) *RateLimiter {
	return newRateLimiter(rate, window)
}
