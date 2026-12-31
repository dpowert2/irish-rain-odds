#!/bin/bash
# Puts the Aimsir app on a Samsung TV (made for the 2020 Frame). Run it on a Mac on the same Wi-Fi as the TV:
#   bash <(curl -fsSL https://dpowert2.github.io/irish-rain-odds/app/tv/install.sh)
# It fetches Samsung's own transfer tool from tizen.org, checks it, sends the app to the TV and opens it.
# It needs no password, and everything it downloads goes in a temporary folder that is removed at the end.
SITE="${AIMSIR_SITE:-https://dpowert2.github.io/irish-rain-odds/app/tv}"
TOOL_URL="http://download.tizen.org/sdk/tizenstudio/official/binary/sdb_4.2.36_macos-64.zip"
TOOL_SUM="0bd307ac8382c857be5c2106dd5b8587b10c1c91ac1e504de8432c8276bc28c5"
APP="AimsirWx01.Aimsir"; DIR="/home/owner/share/tmp/sdk_tools/tmp/"
W="$(mktemp -d)"; SDB="$W/data/tools/sdb"
finish() { [ -x "$SDB" ] && "$SDB" kill-server >/dev/null 2>&1; rm -rf "$W"; }
trap finish EXIT
stop() { echo; echo "$1"; exit 1; }

echo; echo "Aimsir for Samsung TV"; echo
MY="$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null)"
echo "On the TV first:"
echo "  1. Open Apps and press 1 2 3 4 5 on the remote (use the on-screen number pad)."
echo "  2. Turn Developer mode on and enter this Mac's address: ${MY:-see System Settings, Wi-Fi, Details}"
echo "  3. Hold the power button until the TV restarts, then leave it on."
echo
TV="$1"
if [ -z "$TV" ]; then printf "TV address (on the TV: Settings, General, Network, Network Status, IP Settings): "; read -r TV </dev/tty; fi
echo "$TV" | grep -Eq '^[0-9]{1,3}(\.[0-9]{1,3}){3}$' || stop "That does not look like an address. It should be like 192.168.1.40."

echo "Getting Samsung's transfer tool"
curl -fsSL "$TOOL_URL" -o "$W/tool.zip" || stop "The tool did not download. Check this Mac's internet and try again."
[ "$(shasum -a 256 "$W/tool.zip" | cut -d' ' -f1)" = "$TOOL_SUM" ] || stop "The tool is not the version expected, so it was not used."
unzip -qo "$W/tool.zip" -d "$W" && chmod +x "$SDB"
if ! "$SDB" version >/dev/null 2>&1; then
  stop "Samsung's tool needs Rosetta on this Mac. Run this, then start again:
  softwareupdate --install-rosetta --agree-to-license"
fi
for K in new old; do curl -fsSL "$SITE/aimsir-$K.wgt" -o "$W/aimsir-$K.wgt" || stop "The Aimsir app did not download. Try again in a minute."; done

echo "Connecting to the TV"
"$SDB" connect "$TV" >"$W/log" 2>&1; sleep 2
if ! "$SDB" devices | grep "$TV" | grep -q "device"; then
  cat "$W/log"; stop "The TV did not accept the connection. Check that Developer mode is on, that it holds this Mac's address (${MY:-unknown}), and that the TV has restarted since."
fi
S="$("$SDB" devices | grep "$TV" | awk '{print $1}' | head -1)"

DONE=""
for K in new old; do
  echo "Installing"
  "$SDB" -s "$S" push "$W/aimsir-$K.wgt" "$DIR" >"$W/log" 2>&1 || { cat "$W/log"; stop "The app could not be copied to the TV."; }
  "$SDB" -s "$S" shell 0 vd_appuninstall "$APP" >/dev/null 2>&1
  "$SDB" -s "$S" shell 0 vd_appinstall "$APP" "${DIR}aimsir-$K.wgt" >"$W/out-$K" 2>&1
  if grep -qiE "install completed|key\[end\] val\[ok\]" "$W/out-$K" && ! grep -qi "failed" "$W/out-$K"; then DONE=1; break; fi
done
"$SDB" -s "$S" shell 0 rmfile >/dev/null 2>&1
if [ -z "$DONE" ]; then
  echo; cat "$W/out-new" "$W/out-old"
  stop "The TV refused the app. Copy the lines above and send them to Claude. If they mention a certificate, the app needs signing with your own Samsung account, which is a longer route."
fi
"$SDB" -s "$S" shell 0 execute "$APP" >/dev/null 2>&1
echo; echo "Done. Aimsir is on the TV and should be opening now."
echo "To keep it handy: in Apps, highlight Aimsir, press down and choose Add to Home."
