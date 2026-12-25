#!/usr/bin/env bash
# TUAN 3 - Kiem tra compliance: COMPLIANT -> tao sai lech -> NON_COMPLIANT -> Enforce sua lai -> COMPLIANT.
#   ./scripts/14_compliance_demo.sh          chay ca kich ban
#   ./scripts/14_compliance_demo.sh status   chi xem compliance hien tai
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib3.sh"

log "Banner bang chung"; evidence_banner
require_fleet_online
# Lich rate(30 minutes) tu chay quanh phut :10 va :40. Neu no chay giua luc demo, Enforce se sua mat
# sai lech truoc khi kip kiem tra. Chi cho bat dau ngay sau mot lan chay theo lich (FORCE=1 de bo qua).
SCHED_MINUTE="${SCHED_MINUTE:-10}"
if [[ "${1:-}" != "status" && "${FORCE:-0}" != "1" ]]; then
  since=$(( (10#$(date -u +%M) - SCHED_MINUTE + 60) % 30 ))
  if (( since < 2 || since > 8 )); then
    wait_min=$(( (32 - since) % 30 ))
    warn "Chua phai luc chay. Hay chay lai sau khoang $wait_min phut (luc $(TZ=Asia/Ho_Chi_Minh date -d "+$wait_min min" +%H:%M) gio VN)."
    exit 1
  fi
fi
ENFORCE="$(out_of "$CONFIG_STACK" EnforceAssociationId)"
AUDIT="$(out_of "$CONFIG_STACK" AuditAssociationId)"

item_status() { # $1=instance $2=association id
  aws ssm list-compliance-items --resource-ids "$1" --resource-types ManagedInstance \
    --filters "Key=ComplianceType,Values=Association,Type=EQUAL" \
    --query "ComplianceItems[?Id=='$2'].Status | [0]" --output text
}

table() {
  printf '    %-22s %-16s %-16s\n' Instance Enforce Audit
  for id in $IDS; do
    printf '    %-22s %-16s %-16s\n' "$id" "$(item_status "$id" "$ENFORCE")" "$(item_status "$id" "$AUDIT")"
  done
}

last_exec() {
  aws ssm describe-association-executions --association-id "$1" \
    --query 'sort_by(AssociationExecutions,&CreatedTime)[-1].[ExecutionId,Status]' --output text 2>/dev/null || echo "None None"
}

run_assoc() { # $1=association id $2=mo ta
  local before now start=$SECONDS
  before="$(last_exec "$1" | awk '{print $1}')"
  info "Chay association: $2"
  aws ssm start-associations-once --association-ids "$1"
  while :; do
    sleep 15
    now="$(last_exec "$1")"
    if [[ "$(awk '{print $1}' <<<"$now")" != "$before" ]] && [[ "$(awk '{print $2}' <<<"$now")" =~ ^(Success|Failed)$ ]]; then break; fi
    (( SECONDS - start > 420 )) && { warn "Qua 420s, trang thai: $now"; break; }
    info "dang cho... ($((SECONDS - start))s)"
  done
  info "Ket qua lan chay: $(aws ssm describe-association-executions --association-id "$1" \
    --query 'sort_by(AssociationExecutions,&CreatedTime)[-1].[CreatedTime,Status,ResourceCountByStatus]' --output text | tr '\t' ' ')"
  sleep 30
}

expect_all() { # $1=association id $2=COMPLIANT|NON_COMPLIANT $3=mo ta
  local ok=0 id try
  for try in $(seq 1 30); do   # cho toi da ~10 phut: compliance cap nhat tre
    ok=0
    for id in $IDS; do [[ "$(item_status "$id" "$1")" == "$2" ]] && ok=$((ok + 1)); done
    [[ $ok -eq 4 ]] && break
    info "cho compliance cap nhat: $ok/4 may $2 (lan $try/30)"
    sleep 20
  done
  table
  if [[ $ok -eq 4 ]]; then pass "$3: 4/4 may $2"; else fail "$3: chi $ok/4 may $2"; fi
}

if [[ "${1:-}" == "status" ]]; then table; publish_compliance_metric; exit 0; fi

log "Buoc 1: Enforce ap cau hinh chuan"
run_assoc "$ENFORCE" enforce
run_assoc "$AUDIT" audit
expect_all "$AUDIT" COMPLIANT "Sau khi Enforce"
publish_compliance_metric

log "Buoc 2: Co y tao sai lech (sua tay app.conf tren ca 4 may)"
C1="$(aws ssm send-command --document-name AWS-RunShellScript --targets Key=tag:OS,Values=Linux \
  --parameters '{"commands":["echo LOG_LEVEL=DEBUG > /etc/fleetlab/app.conf","cat /etc/fleetlab/app.conf"]}' \
  --query Command.CommandId --output text)"
C2="$(aws ssm send-command --document-name AWS-RunPowerShellScript --targets Key=tag:OS,Values=Windows \
  --parameters '{"commands":["Set-Content C:\\ProgramData\\fleetlab\\app.conf LOG_LEVEL=DEBUG","Get-Content C:\\ProgramData\\fleetlab\\app.conf"]}' \
  --query Command.CommandId --output text)"
wait_command "$C1" 2; wait_command "$C2" 2
show_invocations "$C1"; show_invocations "$C2"

log "Buoc 3: Audit phat hien sai lech"
run_assoc "$AUDIT" audit
expect_all "$AUDIT" NON_COMPLIANT "Sau khi tao sai lech"
publish_compliance_metric
echo ">>> CHUP MAN HINH: Console > Systems Manager > Compliance (dang NON_COMPLIANT), roi go ok va bam Enter"
ans=""
while [[ "$ans" != "ok" ]]; do read -r -p "Go ok de tiep tuc: " ans || break; done

log "Buoc 4: Enforce sua lai, Audit xac nhan"
run_assoc "$ENFORCE" enforce
run_assoc "$AUDIT" audit
expect_all "$AUDIT" COMPLIANT "Sau khi sua"
publish_compliance_metric
summary_and_exit
