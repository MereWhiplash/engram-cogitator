// Dafny model of RateLimiter's per-IP decision logic (internal/api/middleware.go).
// Spec: docs/specs/ratelimit.md. Times are integers (nanoseconds in Go).

datatype State = Fresh | Seen(count: nat, last: int)

// Mirrors RateLimiter.Allow for one IP: returns (new state, allowed).
function Step(s: State, t: int, rate: nat, window: nat): (State, bool)
{
  match s
  case Fresh => (Seen(1, t), true)
  case Seen(c, last) =>
    if t - last > window then (Seen(1, t), true)
    else if c >= rate then (s, false)
    else (Seen(c + 1, t), true)
}

predicate NonDecreasing(ts: seq<int>) { forall i, j :: 0 <= i < j < |ts| ==> ts[i] <= ts[j] }

// Run a trace of request times through Step; returns final state and decisions.
function Run(ts: seq<int>, rate: nat, window: nat): (State, seq<bool>)
  ensures |Run(ts, rate, window).1| == |ts|
{
  if |ts| == 0 then (Fresh, [])
  else
    var (s, ds) := Run(ts[..|ts|-1], rate, window);
    var (s', d) := Step(s, ts[|ts|-1], rate, window);
    (s', ds + [d])
}

// Number of allowed requests whose time lies in [lo, hi].
function CountIn(ts: seq<int>, ds: seq<bool>, lo: int, hi: int): nat
  requires |ts| == |ds|
{
  if |ts| == 0 then 0
  else CountIn(ts[..|ts|-1], ds[..|ds|-1], lo, hi)
       + (if ds[|ds|-1] && lo <= ts[|ts|-1] <= hi then 1 else 0)
}

// ---------- counting helpers ----------

lemma CountZero(ts: seq<int>, ds: seq<bool>, lo: int, hi: int)
  requires |ts| == |ds|
  requires forall i :: 0 <= i < |ts| && ds[i] ==> ts[i] < lo
  ensures CountIn(ts, ds, lo, hi) == 0
{
  if |ts| > 0 { CountZero(ts[..|ts|-1], ds[..|ds|-1], lo, hi); }
}

lemma CountPos(ts: seq<int>, ds: seq<bool>, lo: int, hi: int, k: int)
  requires |ts| == |ds| && 0 <= k < |ts| && ds[k] && lo <= ts[k] <= hi
  ensures CountIn(ts, ds, lo, hi) >= 1
{
  if k < |ts| - 1 { CountPos(ts[..|ts|-1], ds[..|ds|-1], lo, hi, k); }
}

// If every allowed time in [lo, hi] is also in [lo2, hi2], the first count is no bigger.
lemma CountMono(ts: seq<int>, ds: seq<bool>, lo: int, hi: int, lo2: int, hi2: int)
  requires |ts| == |ds|
  requires forall i :: 0 <= i < |ts| && ds[i] && lo <= ts[i] <= hi ==> lo2 <= ts[i] <= hi2
  ensures CountIn(ts, ds, lo, hi) <= CountIn(ts, ds, lo2, hi2)
{
  if |ts| > 0 { CountMono(ts[..|ts|-1], ds[..|ds|-1], lo, hi, lo2, hi2); }
}

// ---------- invariant ----------

// Start time of the current counting epoch (last reset).
ghost function Epoch(ts: seq<int>, rate: nat, window: nat): int
{
  if |ts| == 0 then 0
  else
    var P := ts[..|ts|-1];
    var t := ts[|ts|-1];
    var s := Run(P, rate, window).0;
    if s.Fresh? || t - s.last > window then t else Epoch(P, rate, window)
}

ghost predicate Inv(ts: seq<int>, rate: nat, window: nat)
{
  var (s, ds) := Run(ts, rate, window);
  var E := Epoch(ts, rate, window);
  (|ts| == 0 <==> s.Fresh?) &&
  (s.Seen? ==>
    1 <= s.count <= rate &&
    E <= s.last &&
    (exists k :: 0 <= k < |ts| && ds[k] && ts[k] == s.last) &&
    (forall i :: 0 <= i < |ts| && ds[i] ==> ts[i] <= s.last) &&
    (forall i :: 0 <= i < |ts| && ds[i] ==> ts[i] >= E || ts[i] < E - window) &&
    CountIn(ts, ds, E, s.last) == s.count)
}

lemma InvHolds(ts: seq<int>, rate: nat, window: nat)
  requires rate >= 1 && NonDecreasing(ts)
  ensures Inv(ts, rate, window)
{
  if |ts| == 0 { return; }
  var P := ts[..|ts|-1];
  var t := ts[|ts|-1];
  assert NonDecreasing(P);
  InvHolds(P, rate, window);
  var (s, ds) := Run(P, rate, window);
  var (s', d) := Step(s, t, rate, window);
  var ds' := ds + [d];
  assert Run(ts, rate, window) == (s', ds');
  assert ts[..|ts|-1] == P && ds'[..|ds'|-1] == ds;
  if s.Fresh? {
    assert |P| == 0;
  } else if t - s.last > window {
    // reset: every earlier allowed time is <= old last < t - window
    CountZero(P, ds, t, t);
    var k :| 0 <= k < |ts| - 1 && ds[k] && P[k] == s.last;
    assert ds'[|ts|-1] && ts[|ts|-1] == t;
  } else if s.count >= rate {
    // deny: state unchanged
    var E := Epoch(P, rate, window);
    assert Epoch(ts, rate, window) == E;
    var k :| 0 <= k < |P| && ds[k] && P[k] == s.last;
    assert ds'[k] && ts[k] == s.last;
  } else {
    // increment: new allowed request at t >= old last
    var E := Epoch(P, rate, window);
    assert Epoch(ts, rate, window) == E;
    var k :| 0 <= k < |P| && ds[k] && P[k] == s.last;
    assert s.last <= t;
    CountMono(P, ds, E, t, E, s.last);
    CountMono(P, ds, E, s.last, E, t);
    assert ds'[|ts|-1] && ts[|ts|-1] == t;
  }
}

// spec: ratelimit#S1
lemma S1_Safety(ts: seq<int>, rate: nat, window: nat, a: int)
  requires rate >= 1                      // ratelimit#S3
  requires NonDecreasing(ts)
  ensures CountIn(ts, Run(ts, rate, window).1, a, a + window) <= rate
{
  if |ts| == 0 { return; }
  var P := ts[..|ts|-1];
  var t := ts[|ts|-1];
  assert NonDecreasing(P);
  S1_Safety(P, rate, window, a);
  InvHolds(P, rate, window);
  var (s, ds) := Run(P, rate, window);
  var (s', d) := Step(s, t, rate, window);
  assert Run(ts, rate, window).1 == ds + [d];
  assert (ds + [d])[..|ts|-1] == ds;
  if d && a <= t <= a + window {
    if s.Fresh? {
      assert |P| == 0;
    } else if t - s.last > window {
      CountZero(P, ds, a, a + window);
    } else {
      var E := Epoch(P, rate, window);
      var k :| 0 <= k < |P| && ds[k] && P[k] == s.last;
      assert s.last <= t;
      CountMono(P, ds, a, a + window, E, s.last);
    }
  }
}

// spec: ratelimit#S2
lemma S2_NoStarvation(ts: seq<int>, rate: nat, window: nat, t: int)
  requires rate >= 1
  requires NonDecreasing(ts) && (|ts| == 0 || ts[|ts|-1] <= t)
  requires CountIn(ts, Run(ts, rate, window).1, t - window, t) == 0
  ensures Step(Run(ts, rate, window).0, t, rate, window).1
{
  InvHolds(ts, rate, window);
  var (s, ds) := Run(ts, rate, window);
  if s.Seen? {
    var k :| 0 <= k < |ts| && ds[k] && ts[k] == s.last;
    assert s.last <= t;
    if t - s.last <= window {
      CountPos(ts, ds, t - window, t, k);
    }
  }
}

// The cleanup goroutine deletes visitors idle for more than window.
// Deleting must not change any decision.
function Prune(s: State, t: int, window: nat): State
{
  match s
  case Fresh => Fresh
  case Seen(_, last) => if t - last > window then Fresh else s
}

lemma PruneIsInvisible(s: State, t: int, rate: nat, window: nat)
  ensures Step(Prune(s, t, window), t, rate, window) == Step(s, t, rate, window)
{
}
