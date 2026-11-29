# swift: runs `swift ARGS` (default "build -c release") in the source's Swift package: the root,
# or the shallowest folder with a Package.swift. Output in $OUT/swift.txt. The build folder is kept
# in $CACHE (macOS runners only, where Xcode's Swift is installed).
dir=.
if [ ! -f Package.swift ]; then
  dir=$(find . -maxdepth 3 -name Package.swift -not -path '*/.build/*' | awk '{ print length, $0 }' | sort -n | head -1 | cut -d' ' -f2- | xargs -r dirname)
  [ -n "$dir" ] || { echo "no Package.swift in the source"; exit 2; }
fi
set -- ${ARGS:-build -c release}
set +e
(cd "$dir" && swift "$@" --scratch-path "$CACHE/swift-build") 2>&1 | tee "$OUT/swift.txt"
code=${PIPESTATUS[0]}
exit $code
