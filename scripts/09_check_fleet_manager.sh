#!/usr/bin/env bash
# TUAN 2 - Kiem tra Fleet Manager: giao dien tren Console hien thi cac "managed node" lay tu Systems Manager.
#   Script doc cung nguon du lieu bang CLI (describe-instance-information / describe-instance-properties) de:
#   - xac nhan du 4 node Online, dung 2 Linux + 2 Windows, loai EC2Instance
#   - in thong tin node giong cot cua Fleet Manager (ten, OS, phien ban SSM Agent, IP, lan ping cuoi)
# Phan thao tac tren Console (node details, file system, processes, ...) lam bang tay:
#   xem docs/worklogs/week-02.md muc "Kiem tra Fleet Manager".
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

log "Banner bang chung"
evidence_banner

IDS="$(fleet_ids pending,running)"
if [[ -z "$IDS" ]]; then fail "Khong co EC2 fleet dang chay. Chay ./scripts/06_deploy_fleet.sh truoc."; exit 1; fi
WANT="$(wc -w <<<"$IDS" | xargs)"
FILTER="Key=InstanceIds,Values=${IDS// /,}"

log "1. Managed node (cung du lieu voi Fleet Manager > Managed nodes)"
aws ssm describe-instance-information --filters "$FILTER" \
  --query 'sort_by(InstanceInformationList,&ComputerName)[].[ComputerName,InstanceId,PingStatus,PlatformType,PlatformName,AgentVersion,IPAddress]' \
  --output table

log "2. Doi chieu so luong va loai node"
ONLINE="$(ssm_online_count "$IDS")"
if [[ "$ONLINE" == "$WANT" ]]; then pass "$ONLINE/$WANT node PingStatus=Online"; else fail "Chi $ONLINE/$WANT node Online"; fi
LINUX="$(aws ssm describe-instance-information --filters "$FILTER" --query "length(InstanceInformationList[?PlatformType=='Linux'])" --output text)"
WINDOWS="$(aws ssm describe-instance-information --filters "$FILTER" --query "length(InstanceInformationList[?PlatformType=='Windows'])" --output text)"
if [[ "$LINUX" == "2" ]]; then pass "2 node Linux (Amazon Linux 2023)"; else fail "So node Linux = $LINUX (ky vong 2)"; fi
if [[ "$WINDOWS" == "2" ]]; then pass "2 node Windows (Server 2022)"; else fail "So node Windows = $WINDOWS (ky vong 2)"; fi
NOT_EC2="$(aws ssm describe-instance-information --filters "$FILTER" --query "length(InstanceInformationList[?ResourceType!='EC2Instance'])" --output text)"
if [[ "$NOT_EC2" == "0" ]]; then pass "Tat ca la EC2Instance (khong phai may on-premises)"; else fail "$NOT_EC2 node khong phai EC2Instance"; fi

log "3. Thuoc tinh may (Fleet Manager > Node details)"
ID_JSON="$(printf '"%s",' $IDS)"; ID_JSON="[${ID_JSON%,}]"
if aws ssm describe-instance-properties --max-results 50 \
     --query "sort_by(InstanceProperties[?contains(\`$ID_JSON\`, InstanceId)], &Name)[].[Name,InstanceId,InstanceType,InstanceState,Architecture,AvailabilityZone]" \
     --output table 2>/dev/null; then
  pass "Doc duoc thuoc tinh node bang describe-instance-properties"
else
  warn "describe-instance-properties khong dung duoc (CLI cu / bi chan) - xem node details tren Console"
fi

log "4. Phan bo theo tag (de chon muc tieu cho Run Command / Patch Manager)"
aws ec2 describe-instances --instance-ids $IDS \
  --query "sort_by(Reservations[].Instances[].[Tags[?Key=='Name']|[0].Value, Tags[?Key=='OS']|[0].Value, Tags[?Key=='Patch Group']|[0].Value, Placement.AvailabilityZone], &[0])" \
  --output table

echo
echo "Tren Console: Systems Manager -> Fleet Manager -> Managed nodes -> chon 1 node -> View details."
echo "Windows: thu tab Tools (File system, Processes, Services, Event logs) va Connect > Remote Desktop neu Learner Lab cho phep."
summary_and_exit
