# Scripts Tuần 1

Chạy trong **AWS CloudShell** (đã có sẵn AWS CLI + credentials Learner Lab) hoặc terminal đã cấu hình credentials.

| Script | Việc làm | Có tạo/tốn tài nguyên? |
| --- | --- | --- |
| `00_init_student_info.sh "Họ tên" MSSV github-user` | Thay placeholder trong tài liệu, tạo `config.env` | Không |
| `01_check_prereqs.sh` | Banner bằng chứng, kiểm tra `LabRole`, `LabInstanceProfile`, SSM, số EC2 | Không |
| `02_deploy_foundation.sh` | Validate + deploy `iac/foundation.yaml`, tạo prefix S3 | Có (miễn phí/gần 0 đồng) |
| `03_verify_foundation.sh` | Kiểm tra tồn tại, cấu hình và 3 tag → PASS/FAIL | Không |
| `04_smoke_test_ssm.sh` | 1 EC2 `t3.micro` lên Online → Run Command → tự terminate | ~ $0.01 |
| `05_cleanup_foundation.sh [--yes]` | Terminate EC2 gắn tag, làm rỗng S3, xóa stack | Dọn sạch |

`lib.sh` là thư viện dùng chung (không chạy trực tiếp). Cấu hình ở `config.env` (sao từ `config.env.example`).

Mọi script chặn region ngoài `us-east-1`/`us-west-2` và in *banner* (Account ID, Region, thời gian) để chụp làm minh chứng.


# Scripts Tuần 2

| Script | Việc làm | Tốn tài nguyên? |
| --- | --- | --- |
| `06_deploy_fleet.sh` | Deploy `iac/fleet.yaml`: 4 EC2, chờ 4 node Online | Có (~$0.17/giờ) |
| `07_verify_iam_ssm.sh` | Kiểm tra IAM Role / Instance Profile ↔ Systems Manager (chỉ đọc) | Không |
| `08_check_session_manager.sh` | Session Manager: connection status, start-session, lịch sử phiên | Không |
| `09_check_fleet_manager.sh` | Fleet Manager: managed node, OS, agent | Không |
| `10_run_command_by_tag.sh` | Run Command theo tag OS (lệnh chỉ đọc) | Không đáng kể |
| `11_fleet_power.sh status\|stop\|start` | Dừng / bật lại fleet | Giảm chi phí |
| `12_verify_week2.sh` | Kiểm tra tổng PASS/FAIL | Không |
