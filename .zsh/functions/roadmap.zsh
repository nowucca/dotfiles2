#!/usr/bin/env zsh
#
# Roadmap / private.nowucca.com health check
#

# Check the private site, Cloudflare tunnel, dispatch endpoint and local
# listener on Crux. Prints "✓/✗ <check>"; under each ✗, dimmed lines say how
# to restart it, where its logs are, how to see its status, and which
# dashboard to open. Same format as nowucca-private scripts/status.sh.
# Exits 0 only when every check passes.
function roadmap_status() {
    local uid=$(id -u)
    local log="$HOME/Library/Logs/crux/roadmap-dispatch.log"
    local listener="gui/$uid/com.nowucca.roadmap-dispatch-serve"
    local zt="https://one.dash.cloudflare.com/ (Networks > Tunnels / Access > Applications)"
    local vercel="https://vercel.com/steven-atkinsons-projects-44b93e13/nowucca-private"
    local c rc port ready="" fails=0

    # cloudflared runs as a system daemon if its plist is in /Library/LaunchDaemons
    local cf cf_restart cf_log
    if [[ -f /Library/LaunchDaemons/com.cloudflare.cloudflared.plist ]]; then
        cf="system/com.cloudflare.cloudflared"
        cf_restart="sudo launchctl kickstart -k $cf"
        cf_log="/Library/Logs/com.cloudflare.cloudflared.err.log"
    else
        cf="gui/$uid/com.cloudflare.cloudflared"
        cf_restart="launchctl kickstart -k $cf"
        cf_log="$HOME/Library/Logs/com.cloudflare.cloudflared.err.log"
    fi

    _rs_ok()   { printf '\e[32m✓\e[0m %s\n' "$1"; }
    _rs_fail() { printf '\e[31m✗\e[0m %s\n' "$1"; (( fails++ )); }
    _rs_hint() { printf '\e[2m    → %s\e[0m\n' "$1"; }

    # Fetch a public URL's status code into $c (curl exit code in $rc), resolving
    # the host through Cloudflare DNS instead of the local resolver, which can
    # hold a stale NXDOMAIN for new subdomains. Falls back to dig @1.1.1.1 +
    # --resolve if this curl has no DoH support.
    _rs_public() {
        local url=$1; shift
        local host=${url#https://}; host=${host%%/*}
        c=$(curl -s -m 10 -o /dev/null -w '%{http_code}' \
            --doh-url https://cloudflare-dns.com/dns-query "$@" "$url"); rc=$?
        if (( rc == 2 || rc == 4 || rc == 48 )); then
            local ip=$(dig +short @1.1.1.1 "$host" A | grep -E '^[0-9.]+$' | tail -n 1)
            local -a res=()
            [[ -n $ip ]] && res=(--resolve "$host:443:$ip")
            c=$(curl -s -m 10 -o /dev/null -w '%{http_code}' \
                "${res[@]}" "$@" "$url"); rc=$?
        fi
    }
    _rs_dns_hint() {
        (( rc == 6 )) || return
        _rs_hint "status: could not resolve $1 even via 1.1.1.1; check the DNS record in Cloudflare"
    }
    # The checks above bypass local DNS. Note it (without failing) when this Mac
    # still can't resolve a host, which usually means a stale cached NXDOMAIN.
    _rs_local_dns() {
        command -v dscacheutil >/dev/null || return
        dscacheutil -q host -a name "$1" | grep -q address && return
        _rs_hint "note: this Mac can't resolve $1 yet (stale local DNS cache?)"
        _rs_hint "restart: sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder  (if it persists, the router's cache: restart it or wait for the TTL)"
    }

    # 1. Site: Cloudflare Access should bounce us to its login (302)
    _rs_public https://private.nowucca.com
    if [[ $c == 302 ]]; then
        _rs_ok "site (Access login)"
        _rs_local_dns private.nowucca.com
    else
        _rs_fail "site (HTTP $c, expected 302)"
        _rs_dns_hint private.nowucca.com
        _rs_hint "status: curl -sI https://private.nowucca.com  (200 = Access not in front; 5xx/404 = Vercel)"
        _rs_hint "restart: cd ~/Work/nowucca-private && git pull && vercel --prod"
        _rs_hint "logs: vercel logs private.nowucca.com"
        _rs_hint "dashboard: $vercel"
    fi

    # 2. Tunnel: cloudflared's local /ready endpoint, first port of 20241-20245
    for port in {20241..20245}; do
        c=$(curl -s -m 2 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/ready")
        [[ $c != 000 ]] && { ready=$c; break; }
    done
    if [[ $ready == 200 ]]; then
        _rs_ok "tunnel (cloudflared ready on :$port)"
    else
        if [[ -z $ready ]]; then
            _rs_fail "tunnel (cloudflared not answering on 20241-20245)"
        else
            _rs_fail "tunnel (cloudflared /ready on :$port returned $ready: no edge connections)"
        fi
        _rs_hint "restart: $cf_restart"
        _rs_hint "logs: tail -n 50 $cf_log"
        _rs_hint "status: launchctl print $cf | grep -E 'state|last exit'"
        _rs_hint "dashboard: $zt  (tunnel 'crux' should be HEALTHY)"
    fi

    # 3. Public dispatch endpoint: should be locked by Access (401/403)
    _rs_public https://dispatch.nowucca.com/action -X POST
    if [[ $c == 403 || $c == 401 ]]; then
        _rs_ok "dispatch (locked, $c)"
        _rs_local_dns dispatch.nowucca.com
    else
        _rs_fail "dispatch (HTTP $c, expected 401/403)"
        _rs_dns_hint dispatch.nowucca.com
        case $c in
            000) (( rc == 6 )) || _rs_hint "status: curl exit $rc; curl -sv -X POST https://dispatch.nowucca.com/action 2>&1 | tail -20" ;;
            502|530) _rs_hint "status: tunnel is down even if cloudflared runs; fix the tunnel check first" ;;
            200|404|405) _rs_hint "status: reached the listener without Access; check the dispatch Access app (Service Auth only)" ;;
            *) _rs_hint "status: curl -sv -X POST https://dispatch.nowucca.com/action 2>&1 | tail -20" ;;
        esac
        _rs_hint "restart: $cf_restart"
        _rs_hint "logs: tail -n 50 $cf_log"
        _rs_hint "dashboard: $zt"
    fi

    # 4. Local listener behind the tunnel: rejects unsigned requests (403)
    c=$(curl -s -m 5 -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:8787/action)
    if [[ $c == 403 ]]; then
        _rs_ok "listener (127.0.0.1:8787)"
    else
        _rs_fail "listener (HTTP $c, expected 403)"
        _rs_hint "restart: launchctl kickstart -k $listener"
        _rs_hint "logs: tail -n 50 $log"
        _rs_hint "status: launchctl print $listener | grep -E 'state|last exit'"
    fi

    unfunction _rs_ok _rs_fail _rs_hint _rs_public _rs_dns_hint _rs_local_dns

    if [[ -r $log ]]; then
        printf '\e[2mlast dispatch: %s\e[0m\n' "$(tail -n 1 "$log")"
    fi
    (( fails == 0 ))
}
