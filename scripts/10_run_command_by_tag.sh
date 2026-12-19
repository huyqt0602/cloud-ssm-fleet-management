#!/usr/bin/env bash
# TUAN 2 - Run Command theo TAG tren fleet (khong SSH/RDP), co MaxConcurrency / MaxErrors,
#   output ghi ve S3 (run-command-output/week2/...) va CloudWatch Logs (/fleetlab/run-command).
#   - Linux  : document AWS-RunShellScript        , Targets = tag:OS=Linux
#   - Windows: document AWS-RunPowerShellScript   , Targets = tag:OS=Windows
# Moi lenh chi DOC thong tin (hostname, OS, trang thai SSM Agent, IMDSv1 bi chan) - khong thay doi may.
# Dung duoc de chay lai nhieu lan:  ./scripts/10_run_command_by_tag.sh   (MAX_CONCURRENCY=1 MAX_ERRORS=1 mac dinh)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

MAX_CONCURRENCY="${MAX_CONCURRENCY:-1}"
MAX_ERRORS="${MAX_ERRORS:-1}"

log "Banner bang chung"
evidence_banner

IDS="$(fleet_ids running)"
if [[ -z "$IDS" ]]; then fail "Khong co EC2 fleet dang running."; exit 1; fi
if [[ "$(ssm_online_count "$IDS")" != "$(wc -w <<<"$IDS" | xargs)" ]]; then fail "Chua du node Online. Chay ./scripts/09_check_fleet_manager.sh de xem."; exit 1; fi

BUCKET="$(stack_output ArtifactBucketName)"
LOG_GROUP="$(stack_output RunCommandLogGroupName)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

cat >"$TMP/linux.json" <<'JSON'
{"commands":[
 "echo \"Hostname : $(hostname)\"",
 "echo \"OS       : $(grep PRETTY_NAME /etc/os-release | cut -d= -f2)\"",
 "echo \"Uptime   : $(uptime -p)\"",
 "echo \"SSM Agent: $(systemctl is-active amazon-ssm-agent)\"",
 "echo \"Disk /   : $(df -h / | awk 'NR==2{print $3 \"/\" $2 \" (\" $5 \")\"}')\"",
 "echo \"IMDSv1   : HTTP $(curl -s -o /dev/null -w '%{http_code}' --max-time 3 http://169.254.169.254/latest/meta-data/) (401 = bi chan, IMDSv2 bat buoc)\""
]}
JSON
cat >"$TMP/windows.json" <<'JSON'
{"commands":[
 "Write-Output (\"Hostname : \" + $env:COMPUTERNAME)",
 "Write-Output (\"OS       : \" + (Get-CimInstance Win32_OperatingSystem).Caption)",
 "Write-Output (\"SSM Agent: \" + (Get-Service AmazonSSMAgent).Status)",
 "$d = Get-PSDrive C; Write-Output (\"Disk C   : \" + [math]::Round($d.Used/1GB,1) + \" GB used / \" + [math]::Round(($d.Used+$d.Free)/1GB,1) + \" GB\")",
 "try { Invoke-WebRequest -UseBasicParsing -Uri http://169.254.169.254/latest/meta-data/ -TimeoutSec 3 | Out-Null; Write-Output 'IMDSv1   : cho phep (SAI)' } catch { Write-Output ('IMDSv1   : HTTP ' + [int]$_.Exception.Response.StatusCode + ' (401 = bi chan, IMDSv2 bat buoc)') }"
]}
JSON

wait_command() { # $1 = CommandId, $2 = so may ky vong ; cho den khi du invocation va khong con cai nao dang chay
  local cid="$1" expect="$2" start=$SECONDS total pending
  while :; do
    total="$(aws ssm list-command-invocations --command-id "$cid" --query 'length(CommandInvocations)' --output text)"
    pending="$(aws ssm list-command-invocations --command-id "$cid" \
      --query "length(CommandInvocations[?Status=='Pending'||Status=='InProgress'||Status=='Delayed'])" --output text)"
    [[ "$total" -ge "$expect" && "$pending" == "0" ]] && return 0
    (( SECONDS - start > 300 )) && return 1
    sleep 5
  done
}

run_group() { # $1=ten nhom  $2=document  $3=gia tri tag OS  $4=file tham so  $5=so may ky vong
  local label="$1" doc="$2" os="$3" params="$4" expect="$5" cid ok total
  log "Run Command: $label  (document=$doc, Targets=tag:OS=$os, MaxConcurrency=$MAX_CONCURRENCY, MaxErrors=$MAX_ERRORS)"
  cid="$(aws ssm send-command \
    --document-name "$doc" \
    --targets "Key=tag:OS,Values=$os" \
    --comment "Tuan 2 - $label theo tag" \
    --parameters "file://$params" \
    --max-concurrency "$MAX_CONCURRENCY" --max-errors "$MAX_ERRORS" \
    --output-s3-bucket-name "$BUCKET" --output-s3-key-prefix "run-command-output/week2/$os" \
    --cloud-watch-output-config "CloudWatchOutputEnabled=true,CloudWatchLogGroupName=$LOG_GROUP" \
    --query 'Command.CommandId' --output text)"
  info "CommandId: $cid"
  if ! wait_command "$cid" "$expect"; then warn "Qua 300s van chua xong"; fi
  aws ssm list-command-invocations --command-id "$cid" \
    --query 'sort_by(CommandInvocations,&InstanceName)[].[InstanceName,InstanceId,Status]' --output table
  for id in $(aws ssm list-command-invocations --command-id "$cid" --query 'CommandInvocations[].InstanceId' --output text); do
    echo "----- $id -----"
    aws ssm get-command-invocation --command-id "$cid" --instance-id "$id" --query 'StandardOutputContent' --output text
  done
  ok="$(aws ssm list-command-invocations --command-id "$cid" --query "length(CommandInvocations[?Status=='Success'])" --output text)"
  total="$(aws ssm list-command-invocations --command-id "$cid" --query 'length(CommandInvocations)' --output text)"
  if [[ "$total" == "$expect" && "$ok" == "$expect" ]]; then pass "$label: $ok/$expect may Success"; else fail "$label: $ok Success / $total may (ky vong $expect)"; fi
}

run_group "Linux (AL2023)" AWS-RunShellScript Linux "$TMP/linux.json" 2
run_group "Windows (Server 2022)" AWS-RunPowerShellScript Windows "$TMP/windows.json" 2

log "Output da duoc ghi ve S3?"
sleep 5
if aws s3 ls "s3://$BUCKET/run-command-output/week2/" --recursive | head -8; then pass "Co object output tren S3 (run-command-output/week2/)"; else warn "Chua thay output tren S3 (tre vai giay?)"; fi

echo
echo "Console: Systems Manager -> Run Command -> Command history (chup man hinh), CloudWatch -> Log groups -> $LOG_GROUP"
summary_and_exit
