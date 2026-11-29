"""The release asset name of one shard's build cache, with no readable trace of the source: a hash of
the source, a hash of the recipe and arguments, the platform and the shard. The client computes the
same name."""
import hashlib
import sys

repo, recipe, args, platform, shard, total = sys.argv[1:7]
h = lambda text: hashlib.sha256(text.encode()).hexdigest()
print(f"{h(repo)[:16]}--{h(recipe + chr(10) + args)[:8]}--{platform}--s{shard}of{total}.tgz.age")
