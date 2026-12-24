#!/bin/bash
# Grants Accessibility, input and screen capture on a throwaway GitHub runner.
# Never run this on a real Mac: it edits the privacy database directly.
[[ "${GITHUB_ACTIONS:-}" == true && "${RUNNER_ENVIRONMENT:-}" == github-hosted ]] || { echo "GitHub-hosted runners only"; exit 1; }
sys="/Library/Application Support/com.apple.TCC/TCC.db"
usr="$HOME/Library/Application Support/com.apple.TCC/TCC.db"
csrutil status
for spec in "$@"; do
  client=${spec#*:}; type=${spec%%:*}   # 0 = bundle id, 1 = path
  for service in kTCCServiceAccessibility kTCCServicePostEvent kTCCServiceListenEvent kTCCServiceScreenCapture; do
    sql="INSERT OR REPLACE INTO access (service,client,client_type,auth_value,auth_reason,auth_version,indirect_object_identifier_type,indirect_object_identifier,flags) VALUES('$service','$client',$type,2,3,1,0,'UNUSED',0);"
    sudo sqlite3 "$sys" "$sql" || echo "system insert failed: $service $client"
    sqlite3 "$usr" "$sql" || echo "user insert failed: $service $client"
  done
done
sudo killall tccd 2>/dev/null; sleep 2
sudo sqlite3 "$sys" "select service,client,auth_value from access where service in ('kTCCServiceAccessibility','kTCCServiceScreenCapture','kTCCServicePostEvent')"
