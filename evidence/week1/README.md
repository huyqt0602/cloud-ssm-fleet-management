# MINH CHỨNG TUẦN 1

Đề tài yêu cầu ảnh chụp Console/CLI **thể hiện Account ID, Region và thời gian**.

- Ở Console: Account ID hiển thị khi bấm tên role ở góc phải trên; Region ở thanh trên; thời gian lấy từ **đồng hồ máy tính** (chụp cả thanh taskbar) hoặc CloudShell (`date`).
- Ở CloudShell: các script đều in sẵn *banner* gồm Account ID, Region, thời gian – chụp cả banner.

Lưu ảnh vào thư mục này với đúng tên dưới đây (ảnh tự chụp, **không** dùng ảnh người khác).

| # | Tên file | Nội dung |
| :-: | --- | --- |
| 1 | `01_prereqs_cloudshell.png` | `01_check_prereqs.sh`: banner + LabRole/LabInstanceProfile + EC2 ≤ 4 (5 PASS) |
| 2 | `02a_deploy_script_output.png`, `02b_stack_outputs.png` | `02_deploy_foundation.sh`: stack tạo xong, 5 prefix S3, Outputs |
| 3 | `02_cloudformation_stack.png` | CloudFormation: stack `ssmfleet-foundation` CREATE_COMPLETE (19 tài nguyên) |
| 4 | `03_vpc_resource_map.png` | VPC `fleetlab-vpc` Resource map |
| 5 | `04_security_group_no_inbound.png`, `04b_security_group_outbound.png` | SG: Inbound trống, Outbound 80/443 |
| 6 | `05_s3_bucket_objects.png`, `05b_...tags_encryption.png`, `05c_...block_public_access.png`, `05d_...permissions_policy.png` | S3: 5 prefix, tags, SSE-S3, Block Public Access, bucket policy |
| 7 | `06_parameter_store.png` | 4 tham số `/fleetlab/dev/*` |
| 8 | `07_cloudwatch_log_groups.png` | 2 log group, retention 1 tuần |
| 9 | `08_tags_resource_groups.png` | Bước 9 verify: 15 tài nguyên tag `Project=SSMFleet`, 33 PASS |
| 10 | `09a_verify_script_part1.png`, `09b_verify_script_part2.png` | `03_verify_foundation.sh` toàn bộ PASS |
| 11 | `10_smoke_test_online.png` | Smoke test: node Online sau 17 s, Run Command Success, terminate |
| 12 | `12a_ec2_no_instances.png`, `12b_cost_explorer.png` | Không còn EC2; Cost Explorer $0.00 |

> Chưa có ảnh Fleet Manager (tùy chọn). Ảnh Cost Explorer có khoảng ngày kết thúc 30/11/2026, nên nên chụp lại sau 24 giờ với khoảng 01/12 → hiện tại.
