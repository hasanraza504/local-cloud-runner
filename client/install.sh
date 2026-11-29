#!/usr/bin/env bash
# Install the cloud-run client on this machine and register one harness.
#   client/install.sh NAME OWNER/HARNESS GH_USER [--default]
# Installs the client as $CLOUD_RUN_BIN (default /usr/local/bin/cloud-run). Its file name picks
# the config folder: cloud-run uses ~/.config/cloud-runner, cloud-run-local uses
# ~/.config/cloud-runner-local.
# Creates <config>/NAME.agekey if missing (the key the harness encrypts results for) and prints
# its public half, which goes in the harness variables RESULT_RECIPIENT and SILENT_LOG_RECIPIENT,
# and NAME-cache.agekey for the build caches (its private half is the harness secret
# CACHE_AGE_KEY, its public half the variable CACHE_RECIPIENT).
# With CLOUD_RUN_PRIVATE=1 it also creates NAME-job.agekey: jobs are sent encrypted for its public
# half (kept in runners.json as job_recipient), and its private half is the harness secret
# JOB_AGE_KEY. The harness's workflow must then be the private one.
set -euo pipefail
name=${1:?name}; harness=${2:?owner/harness}; user=${3:?gh user}; default=${4:-}
here=$(cd "$(dirname "$0")" && pwd)
bin=${CLOUD_RUN_BIN:-/usr/local/bin/cloud-run}
mkdir -p "$(dirname "$bin")"
install -m 755 "$here/cloud-run" "$bin"
tool=$(basename "$bin")
dir="$HOME/.config/cloud-runner${tool#cloud-run}"; mkdir -p "$dir"; chmod 700 "$dir"
key="$dir/$name.agekey"
[ -f "$key" ] || age-keygen -o "$key" 2>/dev/null
chmod 600 "$key"
jrec=""
if [ "${CLOUD_RUN_PRIVATE:-}" = 1 ]; then
  jkey="$dir/$name-job.agekey"
  [ -f "$jkey" ] || age-keygen -o "$jkey" 2>/dev/null
  chmod 600 "$jkey"
  jrec=$(age-keygen -y "$jkey")
fi
python3 - "$dir/runners.json" "$name" "$harness" "$user" "$key" "$default" "$jrec" <<'PY'
import json, os, sys
path, name, harness, user, key, default, jrec = sys.argv[1:]
cfg = json.load(open(path)) if os.path.exists(path) else {"default": name, "runners": {}}
cfg["runners"][name] = {"harness": harness, "gh_user": user, "key": key}
if jrec:
    cfg["runners"][name]["job_recipient"] = jrec
if default == "--default" or len(cfg["runners"]) == 1:
    cfg["default"] = name
json.dump(cfg, open(path, "w"), indent=1)
PY
ckey="$dir/$name-cache.agekey"
[ -f "$ckey" ] || age-keygen -o "$ckey" 2>/dev/null
chmod 600 "$ckey"
echo "recipient: $(age-keygen -y "$key")"
echo "cache recipient: $(age-keygen -y "$ckey")"
[ -z "$jrec" ] || echo "job recipient: $jrec"
