# Rate limiter spec
status: approved (2026-12-20)

Covers `RateLimiter` in `internal/api/middleware.go`. Time is per IP, with
non-decreasing request timestamps. `rate` and `window` as passed to
`NewRateLimiter`.

- **ratelimit#S1** — For one IP, at most `rate` requests are allowed in any
  closed time span of length `window`.
  - Example: rate 2, window 10s, requests at 0s, 1s, 2s → allow, allow, deny.
- **ratelimit#S2** — If an IP has no allowed request in the last `window`
  (strictly more than `window` ago), or has never been seen, its next request
  is allowed.
  - Example: rate 2, window 10s, allows at 0s and 1s; request at 11.5s → allow.
- **ratelimit#S3** — The effective rate is at least 1: `NewRateLimiter` clamps
  `rate < 1` to 1, so S1 holds for every configuration.
  - Example: `NewRateLimiter(0, 10s)`: first request allowed, second denied.

Proof: `proofs/ratelimit/RateLimit.dfy` (Dafny model of the decision logic).
Go link: `internal/api/ratelimit_property_test.go` checks S1–S3 against the
real code: spec examples, 3000 random traces, and a bounded exhaustive check
(every trace up to 7 requests, gaps 0..window+1, rates 1..3). Model gap: the
proof covers the model for all inputs; the Go tests cover the real code within
bounds. Together they catch drift, but neither alone closes the gap.
