#!/usr/bin/env zsh
#
# Roadmap / private.nowucca.com health check
#

# Check the private site, Cloudflare tunnel, dispatch endpoint and local
# listener, then show the last dispatcher log line. Four OKs = all up.
# Each FAIL prints how to restart it or where to look next.
function roadmap_status() {
    local log="$HOME/Library/Logs/crux/roadmap-dispatch.log"
    local listener="gui/$(id -u)/com.nowucca.roadmap-dispatch-serve"
    local c fails=0

    _rs_hint() { printf '          -> %s\n' "$@"; }

    # 1. Site: Cloudflare Access should bounce us to its login (302)
    c=$(curl -s -o /dev/null -w '%{http_code}' https://private.nowucca.com)
    if [[ $c == 302 ]]; then
        echo "site      OK (Access login)"
    else
        echo "site      FAIL ($c)"; (( fails++ ))
        _rs_hint "see headers: curl -sI https://private.nowucca.com" \
                 "200 = Access app missing/bypassed (Zero Trust > Access > Applications)" \
                 "5xx/404 = Vercel side: vercel ls nowucca-private, or redeploy from ~/Work/nowucca-private (git pull; vercel --prod)"
    fi

    # 2. Tunnel process on this Mac
    if pgrep -q cloudflared; then
        echo "tunnel    OK (cloudflared running)"
    else
        echo "tunnel    FAIL (cloudflared not running)"; (( fails++ ))
        _rs_hint "find it:  sudo launchctl list | grep -i cloudflared" \
                 "restart:  sudo launchctl kickstart -k system/com.cloudflare.cloudflared" \
                 "logs:     tail -n 50 /Library/Logs/com.cloudflare.cloudflared.err.log"
    fi

    # 3. Public dispatch endpoint: should be locked by Access (401/403)
    c=$(curl -s -o /dev/null -w '%{http_code}' -X POST https://dispatch.nowucca.com/action)
    if [[ $c == 403 || $c == 401 ]]; then
        echo "dispatch  OK (locked, $c)"
    else
        echo "dispatch  FAIL ($c)"; (( fails++ ))
        case $c in
            502|530|1033) _rs_hint "tunnel is down even if cloudflared runs: restart cloudflared (see above)" \
                                   "check tunnel 'crux' is HEALTHY: Zero Trust > Networks > Tunnels" ;;
            200|404|405)  _rs_hint "request reached the listener without Access: check the dispatch Access app (Service Auth only)" ;;
            *)            _rs_hint "curl -sv -X POST https://dispatch.nowucca.com/action 2>&1 | tail -20" ;;
        esac
    fi

    # 4. Local listener behind the tunnel: rejects unsigned requests (403)
    c=$(curl -s -o /dev/null -w '%{http_code}' -X POST http://127.0.0.1:8787/action)
    if [[ $c == 403 ]]; then
        echo "listener  OK"
    else
        echo "listener  FAIL ($c)"; (( fails++ ))
        _rs_hint "restart:  launchctl kickstart -k $listener" \
                 "state:    launchctl print $listener | grep -E 'state|last exit'" \
                 "logs:     tail -n 50 $log"
    fi

    unfunction _rs_hint

    echo
    if [[ -r "$log" ]]; then
        echo "last dispatch log line:"
        tail -n 1 "$log"
    else
        echo "no dispatch log at $log"
    fi
    return $(( fails > 0 ))
}

alias roadmap-status=roadmap_status
