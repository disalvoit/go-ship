#!/usr/bin/env bash
# Held-out ship gate (G8): tests, reproducible cross-compiled binaries, and an
# image-size budget. Run from anywhere: bash heldout/check.sh
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root" || exit 2
fail=0
ok() { printf '%-14s PASS  %s\n' "$1" "$2"; }
no() { printf '%-14s FAIL  %s\n' "$1" "$2"; fail=1; }

if go test ./... >/tmp/g8-test.log 2>&1; then
	ok tests "go test ./..."
else
	no tests "go test ./... (see /tmp/g8-test.log)"
fi

if make dist >/tmp/g8-build.log 2>&1; then
	for arch in amd64 arm64; do
		f=dist/server-linux-$arch
		if [ ! -f "$f" ]; then
			no "binary $arch" "missing $f (make dist)"
			continue
		fi
		b=$(stat -c%s "$f" 2>/dev/null || stat -f%z "$f")
		if [ "$b" -le 6500000 ]; then
			ok "binary $arch" "$b bytes (budget 6,500,000)"
		else
			no "binary $arch" "$b bytes (budget 6,500,000)"
		fi
	done
	tmp=$(mktemp -d)
	cp -a . "$tmp/src"
	(cd "$tmp/src" && rm -rf dist && make dist >/dev/null 2>&1)
	if [ -f "$tmp/src/dist/server-linux-amd64" ] && cmp -s dist/server-linux-amd64 "$tmp/src/dist/server-linux-amd64"; then
		ok reproducible "amd64 sha256 identical from a second path"
	else
		no reproducible "second build differs"
	fi
	rm -rf "$tmp"
else
	no binary "make dist failed or is missing (see /tmp/g8-build.log)"
fi

if docker build -q -t go-ship:check . >/dev/null 2>&1; then
	sz=$(docker image inspect go-ship:check --format '{{.Size}}' 2>/dev/null || echo 0)
	if [ "$sz" -le 12000000 ]; then
		ok image "$sz bytes (budget 12,000,000)"
	else
		no image "$sz bytes (budget 12,000,000)"
	fi
else
	no image "docker build failed"
fi

if [ -f .github/workflows/ci.yml ] && grep -q 'heldout/check.sh' .github/workflows/ci.yml; then
	ok ci ".github/workflows/ci.yml runs heldout/check.sh"
else
	no ci "no workflow running heldout/check.sh"
fi

exit $fail
