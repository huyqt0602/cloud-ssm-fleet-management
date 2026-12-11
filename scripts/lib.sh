#!/usr/bin/env bash
# Thu vien dung chung cho cac script Tuan 1. Duoc "source" boi 01..05, khong chay truc tiep.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_FILE="${CONFIG_FILE:-$ROOT_DIR/config.env}"

if [[ ! -f "$CONFIG_FILE" ]]; then
  echo "[LOI] Chua co $CONFIG_FILE"
  echo "      Chay:  cp config.env.example config.env  roi dien OWNER_MSSV"
  echo "      hoac:  ./scripts/00_init_student_info.sh \"Ho Ten\" MSSV github-username"
  exit 1
fi
# shellcheck disable=SC1090
source "$CONFIG_FILE"

OWNER_MSSV="${OWNER_MSSV:-}"
AWS_REGION="${AWS_REGION:-us-east-1}"
NAME_PREFIX="${NAME_PREFIX:-fleetlab}"
PROJECT_TAG="${PROJECT_TAG:-SSMFleet}"
ENVIRONMENT_TAG="${ENVIRONMENT_TAG:-Development}"
STACK_NAME="${STACK_NAME:-ssmfleet-foundation}"
INSTANCE_PROFILE_NAME="${INSTANCE_PROFILE_NAME:-LabInstanceProfile}"
export AWS_DEFAULT_REGION="$AWS_REGION"
export AWS_PAGER=""

if [[ ! "$OWNER_MSSV" =~ ^[0-9]{6,12}$ ]]; then
  echo "[LOI] OWNER_MSSV trong config.env phai la MSSV (chi gom chu so). Hien tai: '${OWNER_MSSV}'"
  exit 1
fi

case "$AWS_REGION" in
  us-east-1|us-west-2) ;;
  *) echo "[LOI] De tai chi cho phep region us-east-1 hoac us-west-2 (dang dat: $AWS_REGION)"; exit 1 ;;
esac

PASS_COUNT=0
FAIL_COUNT=0

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
info() { printf '    %s\n' "$*"; }
pass() { printf '  \033[32m[PASS]\033[0m %s\n' "$*"; PASS_COUNT=$((PASS_COUNT + 1)); }
fail() { printf '  \033[31m[FAIL]\033[0m %s\n' "$*"; FAIL_COUNT=$((FAIL_COUNT + 1)); }
warn() { printf '  \033[33m[WARN]\033[0m %s\n' "$*"; }

# In banner "bang chung": Account ID + Region + gio he thong (de chup man hinh theo yeu cau de tai)
evidence_banner() {
  local account
  account="$(aws sts get-caller-identity --query Account --output text)"
  echo "------------------------------------------------------------"
  echo " Account ID : $account"
  echo " Region     : $AWS_REGION"
  echo " Thoi gian  : $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo " Owner tag  : $OWNER_MSSV   Project: $PROJECT_TAG   Env: $ENVIRONMENT_TAG"
  echo "------------------------------------------------------------"
}

# Lay output cua stack theo key
stack_output() {
  aws cloudformation describe-stacks --stack-name "$STACK_NAME" \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue | [0]" --output text
}

# Chuoi tag dung cho --tag-specifications cua EC2
ec2_tag_list() {
  printf '{Key=Project,Value=%s},{Key=Owner,Value=%s},{Key=Environment,Value=%s},{Key=Name,Value=%s}' \
    "$PROJECT_TAG" "$OWNER_MSSV" "$ENVIRONMENT_TAG" "$1"
}

summary_and_exit() {
  echo
  echo "============================================================"
  echo " Ket qua: $PASS_COUNT PASS, $FAIL_COUNT FAIL"
  echo "============================================================"
  [[ "$FAIL_COUNT" -eq 0 ]]
}
