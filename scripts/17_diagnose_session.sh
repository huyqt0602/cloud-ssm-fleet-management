#!/usr/bin/env bash
# TUAN 3 - Tim nguyen nhan 'start-session that bai' cua script 08 (tuan 2).
# Gia thuyet: "timeout 90" (khong co --foreground) dua lenh ra khoi nhom tien trinh foreground,
#   session-manager-plugin doc terminal thi bi treo den khi timeout cat (ma thoat 124).
# So sanh A (nhu tuan 2) voi B (--foreground), moi cach 3 lan; ghi ma thoat va so giay.
# PHAI chay truc tiep trong terminal CloudShell (khong pipe).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib3.sh"
export PATH="$HOME/.local/bin:$PATH"

log "Banner bang chung"; evidence_banner
require_fleet_online
ID="$(fleet_output LinuxNode1Id)"
RESULT="session-diagnose.txt"; : >"$RESULT"
info "Instance: $ID | plugin: $(session-manager-plugin --version 2>/dev/null || echo khong-co) | $(aws --version 2>&1)"

trial() { # $1=nhan  cac tham so con lai: lenh timeout
  local label="$1" start rc; shift
  start=$(date +%s)
  set +e
  "$@" aws ssm start-session --target "$ID" --document-name AWS-StartNonInteractiveCommand \
    --parameters '{"command":["hostname"]}'
  rc=$?
  set -e
  echo "$label exit=$rc seconds=$(( $(date +%s) - start ))" | tee -a "$RESULT"
}
for i in 1 2 3; do trial "A-lan$i (timeout 90)" timeout 90; done
for i in 1 2 3; do trial "B-lan$i (timeout --foreground 90)" timeout --foreground 90; done

log "Log SSM Agent lien quan den session tren may"
C="$(aws ssm send-command --document-name AWS-RunShellScript --instance-ids "$ID" \
  --parameters '{"commands":["grep -iE \"session|error\" /var/log/amazon/ssm/amazon-ssm-agent.log | tail -25; tail -10 /var/log/amazon/ssm/errors.log 2>/dev/null || true"]}' \
  --query Command.CommandId --output text)"
wait_command "$C" 1
aws ssm get-command-invocation --command-id "$C" --instance-id "$ID" --query StandardOutputContent --output text

log "TOM TAT (exit=124 nghia la bi timeout cat)"
cat "$RESULT"
