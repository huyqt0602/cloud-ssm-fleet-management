# MINH CHỨNG TUẦN 1

Đề tài yêu cầu ảnh chụp Console/CLI **thể hiện Account ID, Region và thời gian**.

- Ở Console: Account ID hiển thị khi bấm tên role ở góc phải trên; Region ở thanh trên; thời gian lấy từ **đồng hồ máy tính** (chụp cả thanh taskbar) hoặc CloudShell (`date`).
- Ở CloudShell: các script đều in sẵn *banner* gồm Account ID, Region, thời gian – chụp cả banner.

Lưu ảnh vào thư mục này với đúng tên dưới đây (ảnh tự chụp, **không** dùng ảnh người khác).

| # | Tên file | Nội dung cần chụp |
| :-: | --- | --- |
| 1 | `01_prereqs_cloudshell.png` | Kết quả `./scripts/01_check_prereqs.sh` (banner + LabRole/LabInstanceProfile + số EC2 ≤ 4) |
| 2 | `02_cloudformation_stack.png` | CloudFormation → stack `ssmfleet-foundation` trạng thái `CREATE_COMPLETE` (tab Resources) |
| 3 | `03_vpc_resource_map.png` | VPC → `fleetlab-vpc` → Resource map (2 subnet, route table, IGW, S3 endpoint) |
| 4 | `04_security_group_no_inbound.png` | EC2 → Security Groups → `fleetlab-fleet-sg` → tab Inbound rules **trống**, tab Outbound 443/80 |
| 5 | `05_s3_bucket.png` | S3 bucket `fleetlab-<MSSV>-<AccountId>` + 5 prefix; tab Properties (mã hóa, tags) và Permissions (Block public access) |
| 6 | `06_parameter_store.png` | Systems Manager → Parameter Store → 4 tham số `/fleetlab/dev/*` |
| 7 | `07_cloudwatch_log_groups.png` | CloudWatch → Log groups → 2 nhóm, retention 7 ngày |
| 8 | `08_tags_resource_groups.png` | Resource Groups & Tag Editor (hoặc output bước 9 của script verify) cho `Project=SSMFleet` |
| 9 | `09_verify_script_pass.png` | Kết quả `./scripts/03_verify_foundation.sh` – toàn bộ PASS |
| 10 | `10_smoke_test_online.png` | `04_smoke_test_ssm.sh`: managed node **Online** + output Run Command (không SSH) |
| 11 | `11_fleet_manager_online.png` | (nếu kịp) Systems Manager → Fleet Manager thấy node *Online* trong lúc smoke test |
| 12 | `12_ec2_terminated_billing.png` | EC2 không còn instance chạy + Billing/Cost Explorer chi phí tuần 1 |

> Mẹo: với ảnh 10, giữ cửa sổ CloudShell lúc script đang chạy để chụp được cả banner lẫn kết quả.
