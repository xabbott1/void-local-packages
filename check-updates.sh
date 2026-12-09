#!/usr/bin/env bash
# Compare template versions with the latest upstream GitHub release.
# Exits non-zero if any package has an update. GITHUB_TOKEN raises the API rate limit.
# --notify: also send a desktop notification listing the available updates.
set -uo pipefail
cd "$(dirname "$0")"

notify=0
case ${1:-} in
	-n|--notify) notify=1 ;;
esac

api() {
	if [ -n "${GITHUB_TOKEN:-}" ]; then
		curl -fsSL -H "Authorization: Bearer $GITHUB_TOKEN" "$@"
	else
		curl -fsSL "$@"
	fi
}

latest_tag() {
	local repo=$1
	api "https://api.github.com/repos/$repo/releases/latest" |
		grep -o '"tag_name": "[^"]*"' | head -1 | cut -d'"' -f4
}

updates=0
notes=""
printf '%-16s %-10s %-10s %s\n' PACKAGE CURRENT LATEST STATUS
for t in srcpkgs/*/template; do
	pkg=$(basename "$(dirname "$t")")

	# Templates are plain assignments at top level, so sourcing in a subshell
	# resolves variables like ${_gh} and ${version}.
	meta=$( set +u; source "$t"; printf '%s|%s|%s' "$version" "$homepage" "$distfiles" )
	version=${meta%%|*}; rest=${meta#*|}; homepage=${rest%%|*}; distfiles=${rest#*|}

	repo=$(grep -oE 'github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+' <<<"$distfiles $homepage" |
		head -1 | cut -d/ -f2-3)
	case $pkg in
		joplin) repo=laurent22/joplin ;;
	esac
	if [ -z "$repo" ]; then
		printf '%-16s %-10s %-10s %s\n' "$pkg" "$version" "-" "no GitHub repo found"
		continue
	fi

	if [ "$pkg" = ente-auth ]; then
		# Ente tags mobile, desktop and auth releases together; auth ones are auth-v*.
		tag=$(api "https://api.github.com/repos/$repo/releases?per_page=100" |
			grep -o '"tag_name": "auth-v[^"]*"' | head -1 | cut -d'"' -f4)
		latest=${tag#auth-v}
	else
		latest=$(latest_tag "$repo")
		latest=${latest#v}
	fi

	if [ -z "$latest" ]; then
		printf '%-16s %-10s %-10s %s\n' "$pkg" "$version" "-" "check failed ($repo)"
		continue
	fi

	if [ "$latest" = "$version" ]; then
		status=current
	else
		status=UPDATE
		updates=$((updates + 1))
		notes+="$pkg $version -> $latest"$'\n'
	fi
	printf '%-16s %-10s %-10s %s\n' "$pkg" "$version" "$latest" "$status"
done

if [ "$updates" -eq 0 ]; then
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
