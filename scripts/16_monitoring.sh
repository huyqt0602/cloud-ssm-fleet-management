#!/usr/bin/env bash
# TUAN 3 - Alarm + dashboard (IaC) va kiem thu alarm.
#   ./scripts/16_monitoring.sh deploy | test | status
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
source "$(dirname "${BASH_SOURCE[0]}")/lib3.sh"

log "Banner bang chung"; evidence_banner

alarms() { aws cloudwatch describe-alarms --alarm-name-prefix "$NAME_PREFIX-" \
  --query 'MetricAlarms[].[AlarmName,StateValue,MetricName]' --output table; }

case "${1:-}" in
  deploy)
    deploy_stack "$MONITOR_STACK" iac/monitoring.yaml \
      RunCommandLogGroup="$(stack_output RunCommandLogGroupName)" \
      LinuxNode1Id="$(fleet_output LinuxNode1Id)" LinuxNode2Id="$(fleet_output LinuxNode2Id)" \
      WindowsNode1Id="$(fleet_output WindowsNode1Id)" WindowsNode2Id="$(fleet_output WindowsNode2Id)"
    publish_compliance_metric
    alarms
    echo "Dashboard: CloudWatch > Dashboards > $NAME_PREFIX-fleet"
    ;;
  test)
    require_fleet_online
    DOC="$(out_of "$CONFIG_STACK" DocumentName)"
    BUCKET="$(stack_output ArtifactBucketName)"; LG="$(stack_output RunCommandLogGroupName)"
    send() { # $1=mode
      aws ssm send-command --document-name "$DOC" --targets Key=tag:OS,Values=Linux \
        --parameters "mode=$1" --max-errors "100%" \
        --output-s3-bucket-name "$BUCKET" --output-s3-key-prefix run-command-output/week3/manual \
        --cloud-watch-output-config "CloudWatchOutputEnabled=true,CloudWatchLogGroupName=$LG" \
        --query Command.CommandId --output text; }
    log "1. Tao sai lech tren may Linux"
    C="$(aws ssm send-command --document-name AWS-RunShellScript --targets Key=tag:OS,Values=Linux \
      --parameters '{"commands":["echo LOG_LEVEL=DEBUG > /etc/fleetlab/app.conf"]}' --query Command.CommandId --output text)"
    wait_command "$C" 2
    log "2. Run Command Audit (ky vong Failed => alarm)"
    C="$(send Audit)"; wait_command "$C" 2; show_invocations "$C"
    log "3. Cho alarm $NAME_PREFIX-runcommand-failed sang ALARM (toi da 10 phut)"
    ST=""
    for _ in $(seq 1 30); do
      ST="$(aws cloudwatch describe-alarms --alarm-names "$NAME_PREFIX-runcommand-failed" --query 'MetricAlarms[0].StateValue' --output text)"
      info "$ST"; [[ "$ST" == "ALARM" ]] && break; sleep 20
    done
    [[ "$ST" == "ALARM" ]] && pass "Alarm runcommand-failed = ALARM" || fail "Alarm chua sang ALARM (trang thai: $ST)"
    alarms
    echo ">>> CHUP MAN HINH dashboard + alarm, roi bam Enter"; read -r _
    log "4. Sua lai"
    C="$(send Enforce)"; wait_command "$C" 2; show_invocations "$C"
    log "5. Output tren CloudWatch Logs va S3"
    aws logs describe-log-streams --log-group-name "$LG" --order-by LastEventTime --descending --max-items 5 \
      --query 'logStreams[].logStreamName' --output table
    aws s3 ls "s3://$BUCKET/run-command-output/week3/" --recursive | tail -8
    ;;
  status) publish_compliance_metric; alarms ;;
  *) echo "Cach dung: $0 deploy|test|status"; exit 1 ;;
esac
summary_and_exit
