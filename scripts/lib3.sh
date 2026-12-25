#!/usr/bin/env bash
# Ham dung chung cho Tuan 3. Duoc "source" sau lib.sh, khong chay truc tiep.
CONFIG_STACK="${CONFIG_STACK:-ssmfleet-config}"
PATCH_STACK="${PATCH_STACK:-ssmfleet-patch}"
MONITOR_STACK="${MONITOR_STACK:-ssmfleet-monitoring}"

out_of() { # $1=stack $2=OutputKey
  aws cloudformation describe-stacks --stack-name "$1" \
    --query "Stacks[0].Outputs[?OutputKey=='$2'].OutputValue | [0]" --output text
}

deploy_stack() { # $1=stack $2=template  cac tham so con lai: Key=Value
  local stack="$1" tpl="$ROOT_DIR/$2"; shift 2
  aws cloudformation validate-template --template-body "file://$tpl" >/dev/null
  aws cloudformation deploy --stack-name "$stack" --template-file "$tpl" \
    --parameter-overrides NamePrefix="$NAME_PREFIX" ProjectTag="$PROJECT_TAG" \
        OwnerTag="$OWNER_MSSV" EnvironmentTag="$ENVIRONMENT_TAG" "$@" \
    --tags Project="$PROJECT_TAG" Owner="$OWNER_MSSV" Environment="$ENVIRONMENT_TAG" \
    --no-fail-on-empty-changeset
  pass "Stack $stack da hoan tat"
}

require_fleet_online() { # dat bien IDS; dung neu chua du may
  IDS="$(fleet_ids running)"
  local n; n="$(wc -w <<<"$IDS" | xargs)"
  if [[ "$n" != "4" ]]; then fail "Can 4 EC2 dang running (hien co $n). Chay ./scripts/11_fleet_power.sh start"; exit 1; fi
  wait_ssm_online "$IDS" 600 || { fail "Chua du node Online"; exit 1; }
}

wait_command() { # $1=CommandId $2=so may ky vong $3=timeout(giay)
  local cid="$1" expect="$2" limit="${3:-600}" start=$SECONDS total pending
  while :; do
    total="$(aws ssm list-command-invocations --command-id "$cid" --query 'length(CommandInvocations)' --output text)"
    pending="$(aws ssm list-command-invocations --command-id "$cid" \
      --query "length(CommandInvocations[?Status=='Pending'||Status=='InProgress'||Status=='Delayed'])" --output text)"
    [[ "$total" -ge "$expect" && "$pending" == "0" ]] && return 0
    (( SECONDS - start > limit )) && return 1
    info "dang cho... ($((SECONDS - start))s, con $pending/$total may)"
    sleep 15
  done
}

show_invocations() { # $1=CommandId
  aws ssm list-command-invocations --command-id "$1" \
    --query 'sort_by(CommandInvocations,&InstanceName)[].[InstanceName,InstanceId,Status,StatusDetails]' --output table
}

count_noncompliant() { # so may co association NON_COMPLIANT
  aws ssm list-resource-compliance-summaries \
    --filters "Key=ComplianceType,Values=Association,Type=EQUAL" \
    --query "length(ResourceComplianceSummaryItems[?Status=='NON_COMPLIANT' && contains('$(fleet_ids)', ResourceId)])" --output text
}

publish_compliance_metric() {
  local n; n="$(count_noncompliant)"
  aws cloudwatch put-metric-data --namespace FleetLab/Compliance --metric-name NonCompliantNodes \
    --dimensions "Project=$PROJECT_TAG" --value "$n" --unit Count
  info "Da gui metric NonCompliantNodes=$n"
}
