# Cloud runner (local)

Runs a recipe (a build, a test suite split over shards, a type check, any command) on GitHub's
hosted runners: Linux (x64 and ARM) and macOS. The job itself (which source, which ref, which
recipe, which arguments) arrives encrypted for this harness's job key, so the public log shows only
each step's script and exit code, never what ran or on what. Step output and results are encrypted
with age for the owner's Mac and kept as short-lived artifacts. A source that is not on GitHub as
it stands (local changes, unpushed commits, any folder) is uploaded encrypted and deleted after the
run; a private repository is read with a repository-scoped read-only deploy key. No server
credentials are stored here. Manual dispatch only.

Use it through the client on the owner's Mac:

    cloud-run-local run . cargo --os macos-26              # this folder, local changes included
    cloud-run-local run ~/any/folder cmd -- 'make test'    # any folder, git or not
    cloud-run-local run OWNER/REPO jest --ref <sha> --shards 8
    cloud-run-local run . cmd --os ubuntu-24.04-arm -- 'uname -m'
    cloud-run-local add-source OWNER/REPO                  # once per private repository
    cloud-run-local logs RUN_ID

## Recipes

Each recipe is `recipes/<name>.sh`, run in the source checkout with `SRC`, `OUT` (files written
there come back), `ARGS`, `SHARD_INDEX` and `SHARD_TOTAL` set.

| Recipe | Does |
|---|---|
| `cmd` | runs ARGS as a bash command |
| `npm` | `npm ci`, then `npm run ARGS` |
| `tsc` | `npm ci`, then `tsc --noEmit ARGS`; errors in `tsc.txt` |
| `jest` | `npm ci`, then `jest --shard i/N ARGS`; report `jest.json` |
| `vitest` | `npm ci`, then `vitest run --shard i/N ARGS`; report `vitest.json` |
| `suite` | one jarvis-ci suite (ARGS = name) from the source's suite file |
| `cargo` | `cargo ARGS` (default `test --release`) in the Cargo workspace; output `cargo.txt` |
| `swift` | `swift ARGS` (default `build -c release`) in the Swift package; output `swift.txt` |

## Inputs

`job` (age-encrypted for `JOB_AGE_KEY`, base64: a JSON object with `repo`, `ref`, `recipe`, `args`,
`node` (a version, `auto` or `none`), `cache` (`on`/`off`) and `upload`, the name of an encrypted
source in the `jobs` release), `shards` (a JSON list), `os` (`ubuntu-latest`, `ubuntu-24.04-arm`,
`macos-26`, …), `timeout` (minutes per shard), `correlation` (a random run name).
Variables: `RESULT_RECIPIENT`, `SILENT_LOG_RECIPIENT`, `CACHE_RECIPIENT` (age public keys). Secrets:
`JOB_AGE_KEY` (decrypts jobs and uploads), `CACHE_AGE_KEY` (decrypts the build caches) and
`SRC_KEY_<OWNER>_<REPO>` (read-only deploy keys, set by `cloud-run-local add-source`).

What stays public: that runs happen, when, for how long, on which runner image and with how many
shards; each step's script and exit code; the sizes of the encrypted blobs.

## Caches

- `node_modules` is kept in the Actions cache, keyed by the lockfile and a hash of the source. It holds public packages
  only, and recipes skip `npm ci` on a hit.
- Each shard's build cache (`$CACHE`, which is also `$JARVIS_CI_CACHE`: jest transforms,
  tsbuildinfo, eslint) is age-encrypted to `CACHE_RECIPIENT`. It is uploaded as an asset of the
  `cache` release, named by hashes only, but only when it changed, and the next run restores it with the
  `CACHE_AGE_KEY` secret.
- The client mirrors these blobs on the owner's machine and syncs them both ways around every
  run.
