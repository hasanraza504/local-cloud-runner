"""Checks a decrypted job and writes its parts to files the steps read, so no value is ever in a
step's env or inputs (GitHub prints those in the public log).

  job.py JOB.json DIR GITHUB_OUTPUT

Files: repo, ref, recipe, args, node, upload. Step outputs (never printed): secret (the name of the
source's deploy-key secret), cache (on/off), source (a hash naming the source in cache keys).
"""
import hashlib
import json
import os
import re
import sys

job_path, out_dir, outputs = sys.argv[1:4]
job = json.load(open(job_path))
repo = job.get("repo", "")
upload = job.get("upload", "")
if upload:
    if not re.fullmatch(r"[A-Za-z0-9._-]{1,120}\.tgz\.age", upload):
        sys.exit("bad upload name")
elif not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", repo):
    sys.exit("repo must be owner/name")
ref = job.get("ref", "")
if not upload and not re.fullmatch(r"[A-Za-z0-9._/@{}^~-]{1,250}", ref):
    sys.exit("bad ref")
recipe = job.get("recipe", "")
if not re.fullmatch(r"[a-z0-9-]+", recipe):
    sys.exit("bad recipe")
node = job.get("node", "auto")
if not re.fullmatch(r"auto|none|[0-9][0-9.x]*", node):
    sys.exit("bad node version")
files = {"repo": repo, "ref": ref, "recipe": recipe, "args": job.get("args", ""), "node": node, "upload": upload}
for name, value in files.items():
    with open(os.path.join(out_dir, name), "w") as f:
        f.write(value)
secret = "SRC_KEY_" + re.sub(r"[^A-Z0-9]", "_", repo.upper()) if repo and not upload else ""
with open(outputs, "a") as f:
    f.write(f"secret={secret}\n")
    f.write(f"cache={'off' if job.get('cache') == 'off' else 'on'}\n")
    f.write(f"source={hashlib.sha256(repo.encode()).hexdigest()[:16]}\n")
