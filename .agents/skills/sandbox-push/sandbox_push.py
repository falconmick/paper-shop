"""Publish a pinned sandbox commit from a linked checkout."""

import argparse
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]


def git(*args):
    # Git diagnostics may include authenticated remote URLs.
    result = subprocess.run(["git", *args], cwd=ROOT, capture_output=True)
    if result.returncode:
        reason = {
            "rev-parse": "check for a missing commit",
            "remote": f"check the {args[-1]} remote",
            "push": "check origin permissions and non-fast-forward rejections",
        }.get(args[0], "check the checkout and Git configuration")
        raise RuntimeError(f"git {args[0]} failed ({result.returncode}), {reason}")
    return result.stdout.decode(errors="replace").rstrip("\r\n")


def publish(args):
    ref = "refs/heads/" + args.branch
    if not re.fullmatch(r"[0-9a-f]{40}|[0-9a-f]{64}", args.sha):
        raise RuntimeError("Expected a full lowercase commit SHA")
    git("check-ref-format", ref)
    if Path(git("rev-parse", "--show-toplevel")).resolve() != ROOT:
        raise RuntimeError("Unexpected checkout root")
    git("remote", "get-url", "sandbox")
    git("remote", "get-url", "--push", "origin")
    git("fetch", "--no-tags", "sandbox", ref)
    fetched = git("rev-parse", "--verify", "FETCH_HEAD^{commit}")
    if fetched != args.sha:
        raise RuntimeError(f"Expected {args.sha}, sandbox returned {fetched}")
    git("push", "origin", f"{args.sha}:{ref}")
    remote = git("ls-remote", "--exit-code", "--heads", "origin", ref)
    if remote != f"{args.sha}\t{ref}":
        raise RuntimeError(f"Could not verify {ref} at {args.sha} on origin")
    print(f"Verified origin {ref} at {args.sha}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("branch")
    parser.add_argument("sha")
    options = parser.parse_args()
    try:
        publish(options)
    except (RuntimeError, OSError) as error:
        sys.exit(str(error))
