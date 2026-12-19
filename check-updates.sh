#!/usr/bin/env bash
# Compare template versions with the latest upstream GitHub release.
# Exits non-zero if any package has an update. GITHUB_TOKEN raises the API rate limit.
#
#   (default)   live check, print results
#   --cache     live check, print results and store them in the cache file
#   --cached    print the cached results instantly (exit 1 if they contain updates)
#   --notify    live check, plus a desktop notification when updates exist
set -uo pipefail
cd "$(dirname "$0")"

cache_file=${XDG_CACHE_HOME:-$HOME/.cache}/void-local-packages/updates.txt
notify=0
mode=live
case ${1:-} in
	--cache)  mode=cache ;;
	--cached) mode=cached ;;
	--notify) notify=1 ;;
esac

if [ "$mode" = cached ]; then
	if [ ! -f "$cache_file" ]; then
		echo "No cached check yet; run './check-updates.sh --cache' once."
		exit 1
	fi
	printf 'Cached check from %s\n\n' "$(date -r "$cache_file" '+%Y-%m-%d %H:%M %Z')"
	cat "$cache_file"
	grep -q ' UPDATE$' "$cache_file" && exit 1
	exit 0
fi

api() {
	if [ -n "${GITHUB_TOKEN:-}" ]; then
		curl -fsSL --max-time 30 -H "Authorization: Bearer $GITHUB_TOKEN" "$@"
	else
		curl -fsSL --max-time 30 "$@"
	fi
}

# Anonymous GitHub allows only 60 requests/hour per IP; reuse gh's token if logged in.
if [ -z "${GITHUB_TOKEN:-}" ] && command -v gh >/dev/null 2>&1; then
	GITHUB_TOKEN=$(gh auth token 2>/dev/null) || GITHUB_TOKEN=
fi

tags_from() {
	local url=$1 tags
	tags=$(api "$url" 2>/dev/null | grep -o '"tag_name": "[^"]*"' | cut -d'"' -f4)
	if [ -z "$tags" ]; then
		# Occasional 403s from shared IPs; one retry is enough for a daily job.
		sleep 2
		tags=$(api "$url" 2>/dev/null | grep -o '"tag_name": "[^"]*"' | cut -d'"' -f4)
	fi
	printf '%s\n' "$tags"
}

latest_tag() {
	tags_from "https://api.github.com/repos/$1/releases/latest" | head -1
}

updates=0
failures=0
notes=""
report=$(printf '%-16s %-10s %-10s %s' PACKAGE CURRENT LATEST STATUS)$'\n'
for t in srcpkgs/*/template; do
	pkg=$(basename "$(dirname "$t")")

	# Templates are plain assignments at top level, so sourcing in a subshell
	# resolves variables like ${_gh} and ${version}.
	meta=$( set +u; source "$t"; printf '%s|%s|%s' "$version" "$homepage" "$distfiles" )
	version=${meta%%|*}; rest=${meta#*|}; homepage=${rest%%|*}; distfiles=${rest#*|}

	latest=
	if [ "$pkg" = tmog ]; then
		# Platform versions differ, so read the Linux tarball link from the homepage.
		repo=tmog.org
		latest=$(curl -fsSL --max-time 30 https://tmog.org/ 2>/dev/null |
			grep -oE 'TaskManagerOG-[0-9.]+-linux-x86_64\.tar\.gz' | head -1 |
			sed -E 's/^TaskManagerOG-([0-9.]+)-.*/\1/')
		if [ -z "$latest" ]; then
			report+=$(printf '%-16s %-10s %-10s %s' "$pkg" "$version" "-" "Unknown")$'\n'
			continue
		fi
	else
		repo=$(grep -oE 'github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+' <<<"$distfiles $homepage" |
			head -1 | cut -d/ -f2-3)
		case $pkg in
			joplin) repo=laurent22/joplin ;;
		esac
		if [ -z "$repo" ]; then
			report+=$(printf '%-16s %-10s %-10s %s' "$pkg" "$version" "-" "no GitHub repo found")$'\n'
			continue
		fi

		if [ "$pkg" = ente-auth ]; then
			# Ente tags mobile, desktop and auth releases together; auth ones are auth-v*.
			tag=$(tags_from "https://api.github.com/repos/$repo/releases?per_page=100" | grep -m1 '^auth-v')
			latest=${tag#auth-v}
		else
			latest=$(latest_tag "$repo")
			latest=${latest#v}
		fi
	fi

	if [ -z "$latest" ]; then
		report+=$(printf '%-16s %-10s %-10s %s' "$pkg" "$version" "-" "check failed ($repo)")$'\n'
		failures=$((failures + 1))
		continue
	fi

	if [ "$latest" = "$version" ]; then
		status=current
	else
		status=UPDATE
		updates=$((updates + 1))
		notes+="$pkg $version -> $latest"$'\n'
	fi
	report+=$(printf '%-16s %-10s %-10s %s' "$pkg" "$version" "$latest" "$status")$'\n'
done

printf '%s' "$report"

if [ "$mode" = cache ]; then
	if [ "$failures" -gt 0 ]; then
		# Keep the previous results rather than caching a half-broken check.
		echo "Not updating cache: $failures check(s) failed." >&2
	else
		mkdir -p "$(dirname "$cache_file")"
		printf '%s' "$report" >"$cache_file.new" && mv -f "$cache_file.new" "$cache_file"
	fi
fi

if [ "$updates" -eq 0 ]; then
	[ "$failures" -eq 0 ] || exit 1
	exit 0
fi
echo "$updates update(s) available"
if [ "$notify" -eq 1 ]; then
	# Cron-style environments lack the session bus; point at the user's own.
	export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/run/user/$UID}
	export DBUS_SESSION_BUS_ADDRESS=${DBUS_SESSION_BUS_ADDRESS:-unix:path=$XDG_RUNTIME_DIR/bus}
	notify-send -a void-local-packages "Package updates available" "$notes" || true
fi
exit 1
