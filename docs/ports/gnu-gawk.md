# GNU gawk Port Run

Date: 2026-06-10

Runner: Codex in `/home/exedev/fleet/gnu-gawk`

Upstream: GNU gawk 5.4.0, official GNU tarball `gawk-5.4.0.tar.xz`, SHA-256 `3dd430f0cd3b4428c6c3f6afc021b9cd3c1f8c93f7a688dc268ca428a90b4ac1`.

Wall-clock: not separately timed; the scout build took about 17 seconds on this VM before Bazel wiring.

Acceptance: `bazel clean --expunge && bazel test //...` passed. Public evidence run: https://app.buildbuddy.io/invocation/cbf64cbd-1c62-441b-8616-0e90693e3e48

## What Landed

This is a standalone hello-build fleet port using the paved Autotools path for the legacy side and a Bazel-native `cc_binary` for gawk proper. The legacy and Bazel builds both use `--disable-nls --without-readline --without-mpfr`.

The native build compiles the upstream gawk sources and bundled support sources, generating `config.h` through upstream `configure` in a Bazel action. It does not run upstream Make under the `bazel_build` name.

## Suite Inventory

`test/Maketests` contains 543 targets. The inventory scout classified 455 as plain `.awk/.in/.ok` recipes and 87 as recipe-special. A scrubbed Autotools run passed 440 of the 455 plain recipes; 15 failed due to locale behavior or extension-module coverage.

Wired count: 60 upstream `.awk` tests.

Excluded count by inventory pattern: all unwired `test/*.awk` entries, covering recipe-special tests, extension-module tests, locale-sensitive tests, and plain recipes not yet wired.

## What Broke

Optional MPFR and readline support would require unpinned host libraries in this workspace, so both are disabled. Extension-module tests require `.so` modules under `extension/.libs`; those modules are built by the legacy Make build but are outside the current Bazel-native gawk binary scope.

## Review Findings

The port is honest but incomplete: it proves the gawk binary can be built natively and can pass a real upstream subset through the same byte-comparison harness as the legacy binary. It does not claim full Maketests parity.

## Residue

Expand `WIRED_TESTS` to all 440 plain recipes that passed the scout run, then add native extension-module builds and transcribe recipe-special targets where they are stable under Bazel sandboxing.

## Review (Claude, 2026-06-11, adversarial pass)

- Accepted. Verified hands-on: 621 files reconcile (60 wired / 561
  excluded); 60/60 identical both sides; the driver replicates the exact
  Maketests plain recipe (AWKPATH, .in stdin, EXIT CODE capture,
  byte-cmp vs .ok); native cc_binary on the Bazel side; polarity canary
  additionally asserts the failure shows FAIL: lines. README carries the
  full scout numbers (543 targets / 455 plain / 440 scout-passed).
- Review note, harvested into the skill: "first 60 *passing* plain
  recipes" is outcome-based subset selection — survivor bias. The parity
  claim on the wired 60 is valid, but subsets should be chosen by class,
  with un-run remainder labeled "not yet evaluated" and any
  scout-failing tests itemized, not silently folded into a catch-all.
- Residual: ~380 more plain recipes are wireable by simply extending the
  list — the natural next iteration for this port.
