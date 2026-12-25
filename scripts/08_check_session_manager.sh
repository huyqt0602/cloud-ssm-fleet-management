#!/usr/bin/env bash
# TUAN 2 - Kiem tra Session Manager: mo phien shell vao EC2 KHONG can SSH/RDP, khong co cong 22/3389.
#   1) get-connection-status: Systems Manager xac nhan co the mo phien toi tung may
#   2) (CloudShell/CLI) start-session voi AWS-StartNonInteractiveCommand -> chay 1 lenh roi dong phien
#   3) Liet ke lich su phien (describe-sessions) - gom ca phien ban mo bang tay tren Console
# Phien tuong tac tren trinh duyet lam bang tay: xem docs/worklogs/week-02.md muc "Kiem tra Session Manager".
# Can plugin: session-manager-plugin. Script tu thu cai vao ~/.local/bin (CloudShell Linux) neu chua co.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

log "Banner bang chung"
evidence_banner

IDS="$(fleet_ids running)"
if [[ -z "$IDS" ]]; then fail "Khong co EC2 fleet dang running. Chay ./scripts/06_deploy_fleet.sh hoac 11_fleet_power.sh start"; exit 1; fi

# ---------------------------------------------------------------------------
install_plugin() {
  local arch dir rpm
  case "$(uname -m)" in x86_64) arch=linux_64bit ;; aarch64|arm64) arch=linux_arm64 ;; *) return 1 ;; esac
  command -v rpm2cpio >/dev/null && command -v cpio >/dev/null && command -v curl >/dev/null || return 1
  dir="$(mktemp -d)"; rpm="$dir/smp.rpm"
  curl -fsSL -o "$rpm" "https://s3.amazonaws.com/session-manager-downloads/plugin/latest/$arch/session-manager-plugin.rpm" || return 1
  ( cd "$dir" && rpm2cpio smp.rpm | cpio -idm >/dev/null 2>&1 ) || return 1
  mkdir -p "$HOME/.local/bin"
  cp "$dir/usr/local/sessionmanagerplugin/bin/session-manager-plugin" "$HOME/.local/bin/" || return 1
  chmod +x "$HOME/.local/bin/session-manager-plugin"
}
export PATH="$HOME/.local/bin:$PATH"

log "1. Systems Manager xac nhan ket noi Session Manager toi tung may"
for id in $IDS; do
  NAME="$(aws ec2 describe-tags --filters "Name=resource-id,Values=$id" "Name=key,Values=Name" --query 'Tags[0].Value' --output text)"
  ST="$(aws ssm get-connection-status --target "$id" --query 'Status' --output text 2>/dev/null || echo error)"
  if [[ "$ST" == "connected" ]]; then pass "$NAME ($id): Session Manager = connected"; else fail "$NAME ($id): Session Manager = $ST"; fi
done

log "2. Mo phien khong tuong tac tu CLI (khong SSH/RDP)"
if ! command -v session-manager-plugin >/dev/null; then
  info "Chua co session-manager-plugin -> thu cai tu dong vao ~/.local/bin ..."
  if install_plugin && command -v session-manager-plugin >/dev/null; then pass "Da cai session-manager-plugin"; else warn "Khong cai duoc plugin tu dong. Bo qua muc 2; dung Console (xem huong dan) hoac cai plugin thu cong."; fi
fi
if command -v session-manager-plugin >/dev/null; then
  for id in $IDS; do
    NAME="$(aws ec2 describe-tags --filters "Name=resource-id,Values=$id" "Name=key,Values=Name" --query 'Tags[0].Value' --output text)"
    OS="$(aws ec2 describe-tags --filters "Name=resource-id,Values=$id" "Name=key,Values=OS" --query 'Tags[0].Value' --output text)"
    if [[ "$OS" == "Windows" ]]; then
      PARAMS='{"command":["hostname; (Get-CimInstance Win32_OperatingSystem).Caption; whoami"]}'
      EXPECT='ssm-user'
    else
      # Agent tach chuoi bang shlex roi exec truc tiep (khong qua shell) => phai boc bash -c.
      PARAMS="{\"command\":[\"bash -c 'hostname; grep PRETTY_NAME /etc/os-release; whoami'\"]}"
      EXPECT='Amazon Linux 2023'
    fi
    echo "----- $NAME ($OS) -----"
    OUT="$(mktemp)"; START=$SECONDS
    set +e
    timeout --foreground 90 aws ssm start-session --target "$id" \
      --document-name AWS-StartNonInteractiveCommand --parameters "$PARAMS" 2>&1 | tee "$OUT"
    RC=${PIPESTATUS[0]}
    set -e
    info "ma thoat=$RC, thoi gian=$((SECONDS - START))s"
    # PASS chi khi output THAT co ket qua mong doi va khong co loi exec
    if [[ $RC -eq 0 ]] && grep -q "$EXPECT" "$OUT" && ! grep -qE 'exec: |executable file not found' "$OUT"; then
      pass "$NAME: output dung (co '$EXPECT')"
    elif [[ $RC -eq 124 ]]; then
      fail "$NAME: start-session bi timeout sau 90s"
    else
      fail "$NAME: output khong dung mong doi (ma thoat $RC)"
    fi
    rm -f "$OUT"
  done
fi

log "3. Lich su phien (describe-sessions, 15 phien gan nhat)"
aws ssm describe-sessions --state History --max-results 15 \
  --query 'Sessions[].[SessionId,Target,Status,StartDate,Owner]' --output table || warn "Khong doc duoc lich su phien"
aws ssm describe-sessions --state Active \
  --query 'length(Sessions)' --output text | xargs -I{} echo "    Phien dang mo: {}"

echo
echo "Kiem tra bao mat: Security Group khong co rule inbound => khong co cong 22/3389; phien di qua ssmmessages (443, agent ket noi RA)."
summary_and_exit
