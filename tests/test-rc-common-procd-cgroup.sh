#!/bin/sh
# C-01 regression: a service stop/restart run from inside its own procd
# cgroup must move the calling shell out before procd_kill, otherwise new
# procd (e9c33ebe, cgroup.kill) SIGKILLs the shell before start() runs.
# Offline only: no cgroup writes, no init dispatch, no services are touched.
set -eu

root=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
rc=${1:-$root/package/base-files/files/etc/rc.common}
[ -f "$rc" ] || { echo "FAIL: rc.common not found: $rc" >&2; exit 1; }

tmp=$(mktemp -d "${TMPDIR:-/tmp}/procd-cgroup.XXXXXX")
cleanup()
{
	status=$?
	trap - EXIT HUP INT TERM
	rm -rf "$tmp"
	exit "$status"
}
trap cleanup EXIT HUP INT TERM

checks=0
fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
pass() { checks=$((checks + 1)); printf 'PASS: %s\n' "$1"; }

# Extract the shipped helper verbatim; this avoids duplicating its logic.
awk '
	index($0, "_procd_leave_cgroup() {") { grab = 1 }
	grab { print }
	grab && $0 ~ /^[[:space:]]*}[[:space:]]*$/ { exit }
' "$rc" > "$tmp/helper.sh"
[ -s "$tmp/helper.sh" ] || fail 'shipped _procd_leave_cgroup helper not found'
# shellcheck disable=SC1091
. "$tmp/helper.sh"

# Static ordering: helper must be called before procd_kill inside stop().
awk '
	/^[[:space:]]*stop\(\)[[:space:]]*\{/ { in_stop = 1; next }
	in_stop && /_procd_leave_cgroup / { leave = NR }
	in_stop && /procd_kill / { kill = NR }
	in_stop && /^[[:space:]]*}/ {
		if (leave && kill && leave < kill) good = 1
		in_stop = 0
	}
	END { exit !good }
' "$rc" || fail 'stop() does not call _procd_leave_cgroup before procd_kill'
pass 'stop() calls _procd_leave_cgroup before procd_kill'

mkdir -p "$tmp/cg"
: > "$tmp/cg/cgroup.procs"
printf '0::/services/dropbear/instance1\n' > "$tmp/in-service.cgroup"
printf '0::/services/dnsmasq/instance1\n' > "$tmp/other-service.cgroup"
printf '0::/\n' > "$tmp/root.cgroup"

_procd_leave_cgroup dropbear "$tmp/in-service.cgroup" "$tmp/cg"
grep -Fxq "$$" "$tmp/cg/cgroup.procs" || fail 'caller in own service cgroup was not moved to root cgroup'
pass 'caller inside its own service cgroup is moved out'

: > "$tmp/cg/cgroup.procs"
_procd_leave_cgroup dropbear "$tmp/other-service.cgroup" "$tmp/cg"
[ ! -s "$tmp/cg/cgroup.procs" ] || fail 'caller in another service cgroup was moved'
pass 'caller in another service cgroup is not moved'

: > "$tmp/cg/cgroup.procs"
_procd_leave_cgroup dropbear "$tmp/root.cgroup" "$tmp/cg"
[ ! -s "$tmp/cg/cgroup.procs" ] || fail 'caller already in root cgroup was rewritten'
pass 'caller already outside services is not moved'

_procd_leave_cgroup dropbear "$tmp/missing.cgroup" "$tmp/cg" || fail 'missing cgroup file returned non-zero'
[ ! -s "$tmp/cg/cgroup.procs" ] || fail 'missing cgroup file caused a write'
pass 'missing cgroup file is non-fatal'

_procd_leave_cgroup dropbear "$tmp/in-service.cgroup" "$tmp/no-such-root" || fail 'cgroup write failure returned non-zero'
pass 'cgroup write failure is non-fatal'

printf 'rc-common-procd-cgroup: PASS (%s checks)\n' "$checks"
