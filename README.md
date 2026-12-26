# gitbig

**Your repo is 2 GB. The checkout is 20 MB. Where did the other 1.98 GB go?**

`gitbig` answers that. It breaks down what's eating space in a git repo — the working tree, the `.git` object database, packfiles vs. loose objects, and the largest blobs in your history (including unreachable ones that still consume space until `git gc`). For each big blob it tells you the path, the commit that introduced it, and the author — exactly what you need to feed `git filter-repo`.

**Zero dependencies.** One Python file. Needs only `python3` and `git`. No `pip install`, no virtualenv, nothing to break.

## Install

```bash
# single file, anywhere on your PATH
curl -L https://raw.githubusercontent.com/vikvippro-bot/gitbig/main/gitbig \
  -o /usr/local/bin/gitbig
chmod +x /usr/local/bin/gitbig
```

Or just grab the file and run `./gitbig /path/to/repo`.

## Usage

```text
gitbig [path]                  report on repo at path (default: cwd)
gitbig --top N                 show N largest history objects (default 10)
gitbig --json                  machine-readable output
gitbig --tree-only             skip history scan, just analyze the checkout
gitbig --no-tree               skip working-tree scan, just analyze objects
gitbig --attrib-timeout N      max seconds for the commit-attribution pass (default 60)
```

## Example

```text
$ gitbig ~/some-project
gitbig — /home/you/some-project
================================================================

Working tree : 1.2 GB
Top entries in checkout:
     900.0 MB  node_modules   ████████████████████
     210.0 MB  .venv          █████
      60.0 MB  data           █

.git directory: 1.9 GB
  packfiles: 1.7 GB   loose objects: 200.0 MB

Object database: 4821 blobs, 2.1 GB total (pre-compression)

Top 5 largest objects:
      SIZE  COMMIT     DATE        AUTHOR             PATH
   512.0 MB  a1b2c3d4e5  2024-03-01  alice  assets/demo-video.mp4
   300.0 MB  f6g7h8i9j0  2023-11-15  bob    models/weights.bin
   220.0 MB  1z2x3c4v5b  2024-01-20  alice  data/raw-dump.zip
   180.0 MB  9m8n7b6v5c  2023-08-02  carol  vendor/sdk.tar.gz
   150.0 MB  4k5j6h7g8f  2024-02-11  bob    (unreachable — ZIP archive)

History size added per author:
   812.0 MB    120 blobs  alice
   450.0 MB     80 blobs  bob
   180.0 MB     35 blobs  carol
```

The last row is the money shot: a **150 MB ZIP that no ref points at**. Someone committed it, then deleted it, but it's still sitting in `.git` eating space. `git gc --prune=now` reclaims it — gitbig just told you what you're about to reclaim.

## Why it's fast (and doesn't hang)

- **Object sizes** come from `git cat-file --batch-all-objects` — one pass over the object database, no history walk. Tested on a 114k-commit / 716k-object repo in ~3 seconds.
- **Attribution** (path + author + introducing commit) uses a timeout-bounded history walk. On enormous repos it degrades to partial results instead of hanging for ten minutes.
- **Partial-clone safe.** Naive tools call `git cat-file --batch-check` on blobs that aren't local, which triggers a lazy promisor fetch that hangs for minutes on `blob:none` clones. gitbig never shells out for objects outside the local object database.

## Exit codes

`0` ok · `1` problem · `2` usage/config error — so it drops straight into cron or CI.

## License

MIT

## Donations

If this saved you an afternoon of `git filter-repo` archaeology, tips are welcome — BTC (on-chain):

```
bc1q7tfzdsne9kfwvlhl4d779av54c5x7j83syzadz
```