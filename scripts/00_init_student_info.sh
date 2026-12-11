#!/usr/bin/env bash
# Dien thong tin sinh vien MOT LAN vao tat ca tai lieu (thay cac placeholder {{...}}) va tao config.env.
# Cach dung:  ./scripts/00_init_student_info.sh "Nguyen Van A" 24110123 github-username
set -euo pipefail

if [[ $# -ne 3 ]]; then
  echo "Cach dung: $0 \"Ho va ten\" MSSV github-username"
  exit 1
fi

NAME="$1"; MSSV="$2"; GH_USER="$3"
if [[ ! "$MSSV" =~ ^[0-9]{6,12}$ ]]; then
  echo "[LOI] MSSV phai chi gom chu so"; exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

# Thay placeholder trong tai lieu (khong dong vao scripts/ va .git/)
while IFS= read -r f; do
  sed -i \
    -e "s|{{STUDENT_NAME}}|${NAME//|/\\|}|g" \
    -e "s|{{MSSV}}|${MSSV}|g" \
    -e "s|{{GITHUB_USER}}|${GH_USER}|g" \
    "$f"
  echo "  cap nhat: $f"
done < <(grep -rl --include='*.md' --include='*.mmd' -e '{{STUDENT_NAME}}' -e '{{MSSV}}' -e '{{GITHUB_USER}}' . \
          | grep -v -e '^./scripts/' -e '^./.git/' || true)

if [[ ! -f config.env ]]; then
  cp config.env.example config.env
fi
sed -i "s|^OWNER_MSSV=.*|OWNER_MSSV=${MSSV}|" config.env
echo
echo "Da tao/cap nhat config.env (OWNER_MSSV=${MSSV})."
echo "Tiep theo:  ./scripts/01_check_prereqs.sh"
