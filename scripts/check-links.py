#!/usr/bin/env python3
"""Check the links in the documentation files.

Usage: python3 scripts/check-links.py [--offline] FILE...

Local links must point at files that exist, and links to a heading of
the same Markdown file must match a heading.  Web links are fetched
unless --offline is given.

A link is broken when its file or heading is missing, or when the web
server answers with an error such as 404.  A web address that cannot be
reached at all (a timeout or a refused connection) is reported as
unreachable.  That is a warning, because it says more about the network
than about the link.  The exit status is 1 only when a link is broken.
"""

import os
import re
import sys
import urllib.error
import urllib.request

MARKDOWN_LINK = re.compile(r"!?\[[^\]]*\]\(([^)\s]+)\)")
BARE_URL = re.compile(r"https?://[^\s<>()\"'`{}\]]+")
TEXINFO_URL = re.compile(r"@(?:url|uref)\{([^},]+)")
# Web addresses that hold one of these strings are examples for the
# reader to fill in, so they are not fetched.
PLACEHOLDERS = ("example.com", "localhost", "YOUR-USERNAME")
USER_AGENT = "Mozilla/5.0 (compatible; beamer-section-fold-link-check)"
UNREACHABLE = "unreachable"


def heading_anchor(heading):
    """Return the GitHub anchor for a Markdown heading."""
    text = re.sub(r"[`*_]", "", heading.strip().lower())
    text = re.sub(r"[^\w\- ]", "", text)
    return text.replace(" ", "-")


def links_in(path):
    """Return the set of link targets found in the file at path."""
    with open(path, encoding="utf-8") as handle:
        text = handle.read()
    targets = set(BARE_URL.findall(text)) | set(TEXINFO_URL.findall(text))
    if path.endswith(".md"):
        targets |= set(MARKDOWN_LINK.findall(text))
    anchors = {heading_anchor(h) for h in re.findall(r"^#+ (.*)$", text, re.M)}
    return {t.rstrip(".,;:") for t in targets}, anchors


def url_problem(url):
    """Return None when the web address answers, or else the reason.
    The reason starts with UNREACHABLE when no answer came back."""
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    reason = ""
    for _attempt in range(2):
        try:
            with urllib.request.urlopen(request, timeout=15) as response:
                return None if response.status < 400 else str(response.status)
        except urllib.error.HTTPError as error:
            # Some sites refuse scripts but serve browsers.
            return None if error.code in (403, 429) else str(error.code)
        except (urllib.error.URLError, OSError) as error:
            reason = f"{UNREACHABLE}: {error}"
    return reason


def main(arguments):
    offline = "--offline" in arguments
    files = [a for a in arguments if a != "--offline"]
    broken = 0
    unreachable = 0
    checked = 0
    for path in files:
        targets, anchors = links_in(path)
        for target in sorted(targets):
            problem = None
            if target.startswith("http"):
                if offline or any(p in target for p in PLACEHOLDERS):
                    continue
                problem = url_problem(target)
            elif target.startswith("#"):
                if target[1:] not in anchors:
                    problem = "no such heading"
            elif target.startswith("mailto:"):
                continue
            else:
                local = os.path.join(os.path.dirname(path), target.split("#")[0])
                if not os.path.exists(local):
                    problem = "no such file"
            checked += 1
            if problem and problem.startswith(UNREACHABLE):
                unreachable += 1
                print(f"WARNING {path}: {target} ({problem})")
            elif problem:
                broken += 1
                print(f"BROKEN {path}: {target} ({problem})")
    print(f"linkcheck: {checked} links checked, {broken} broken, "
          f"{unreachable} unreachable")
    return 1 if broken else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
