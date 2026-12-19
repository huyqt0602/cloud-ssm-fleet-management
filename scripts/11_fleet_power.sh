#!/usr/bin/env bash
# TUAN 2 - Kiem soat chi phi: dung / bat lai / xem trang thai fleet 4 EC2 (khong xoa may, giu nguyen cau hinh).
#   ./scripts/11_fleet_power.sh status   (mac dinh)  xem trang thai + node Online
#   ./scripts/11_fleet_power.sh stop     CUOI MOI BUOI LAM VIEC: stop 4 EC2 (chi con tinh phi EBS rat nho)
#   ./scripts/11_fleet_power.sh start    DAU BUOI: start lai 4 EC2 va cho node Online
# Luu y Learner Lab: public IP doi sau khi stop/start - khong anh huong vi SSM Agent tu dang ky lai.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

ACTION="${1:-status}"
log "Banner bang chung"
evidence_banner

case "$ACTION" in
  status)
    IDS="$(fleet_ids)"
    if [[ -z "$IDS" ]]; then info "Khong co EC2 fleet (stack $FLEET_STACK_NAME chua tao hoac da xoa)."; exit 0; fi
    log "Trang thai fleet"
    fleet_table "$IDS"
    info "Managed node Online: $(ssm_online_count "$IDS")/$(wc -w <<<"$IDS" | xargs)"
    ;;
  stop)
    IDS="$(fleet_ids pending,running)"
    if [[ -z "$IDS" ]]; then info "Khong co may nao dang chay."; else
      log "Stop fleet: $IDS"
      # shellcheck disable=SC2086
      aws ec2 stop-instances --instance-ids $IDS >/dev/null
      # shellcheck disable=SC2086
      aws ec2 wait instance-stopped --instance-ids $IDS
      pass "Da stop $(wc -w <<<"$IDS" | xargs) EC2"
    fi
    log "Con EC2 nao dang chay trong tai khoan?"
    RUNNING="$(aws ec2 describe-instances --filters "Name=instance-state-name,Values=pending,running" \
      --query 'length(Reservations[].Instances[])' --output text)"
    if [[ "$RUNNING" == "0" ]]; then pass "0 EC2 dang chay => khong con phi EC2"; else warn "Con $RUNNING EC2 dang chay (kiem tra bang tay tren Console)"; fi
    fleet_table "$(fleet_ids)"
    echo "Chup man hinh EC2 -> Instances (stopped) lam minh chung. Ngay mai: ./scripts/11_fleet_power.sh start"
    ;;
  start)
    IDS="$(fleet_ids stopped,stopping)"
    if [[ -z "$IDS" ]]; then
      info "Khong co may nao dang dung."
    else
      log "Start fleet: $IDS"
      # shellcheck disable=SC2086
      aws ec2 wait instance-stopped --instance-ids $IDS
      # shellcheck disable=SC2086
      aws ec2 start-instances --instance-ids $IDS >/dev/null
      # shellcheck disable=SC2086
      aws ec2 wait instance-running --instance-ids $IDS
      pass "Da start $(wc -w <<<"$IDS" | xargs) EC2"
    fi
    ALL="$(fleet_ids pending,running)"
    log "Cho node Online tren Systems Manager"
    if [[ -n "$ALL" ]] && wait_ssm_online "$ALL" 900; then pass "Tat ca node Online"; else fail "Chua du node Online"; fi
    fleet_table "$ALL"
    ;;
  *)
    echo "Cach dung: $0 [status|stop|start]"; exit 1 ;;
esac
summary_and_exit
