# cargo: runs `cargo ARGS` (default "test --release") in the source's Cargo workspace: the root,
# or the shallowest folder whose Cargo.toml has [workspace]. Output in $OUT/cargo.txt. The
# registry and the target folder are kept in $CACHE; a target folder over 1.5 GB is not kept.
dir=.
if [ ! -f Cargo.toml ]; then
  dir=$(find . -maxdepth 3 -name Cargo.toml -not -path '*/target/*' -exec grep -l '^\[workspace\]' {} + 2>/dev/null | awk '{ print length, $0 }' | sort -n | head -1 | cut -d' ' -f2- | xargs -r dirname)
  [ -n "$dir" ] || { echo "no Cargo workspace in the source"; exit 2; }
fi
export CARGO_HOME="$CACHE/cargo-home" CARGO_TARGET_DIR="$CACHE/target" CARGO_INCREMENTAL=0 CARGO_TERM_COLOR=never
export PATH="$HOME/.cargo/bin:$PATH"
set +e
(cd "$dir" && bash -c "cargo ${ARGS:-test --release}") 2>&1 | tee "$OUT/cargo.txt"
code=${PIPESTATUS[0]}
set -e
# Keep the cache small: only what speeds up the next build.
rm -rf "$CARGO_HOME/registry/src" "$CARGO_TARGET_DIR"/*/incremental
if [ "$(du -sm "$CARGO_TARGET_DIR" 2>/dev/null | cut -f1)" -gt 1500 ] 2>/dev/null; then
  echo "target folder over 1.5 GB: not kept"; rm -rf "$CARGO_TARGET_DIR"
fi
exit $code
