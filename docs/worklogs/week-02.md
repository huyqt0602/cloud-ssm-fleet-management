# BÁO CÁO TIẾN ĐỘ TUẦN 2

**Nội dung công việc đã thực hiện**

- File báo cáo tuần 2: https://github.com/huyqt0602/cloud-ssm-fleet-management/blob/main/docs/Bao%20cao%20tuan%202%20-%20SSM%20Fleet.docx
- GitHub Repository: https://github.com/huyqt0602/cloud-ssm-fleet-management
- Thời gian: 14/12/2026 – 20/12/2026 · **Tổng số giờ thực hiện: 13 giờ** (yêu cầu tối thiểu 8 giờ/tuần) – bảng chi tiết ở mục “Số giờ thực hiện” bên dưới.

## 1. Hoàn thiện sơ đồ kiến trúc hệ thống (phiên bản 2)

- Cập nhật sơ đồ kiến trúc tổng thể: thêm fleet 4 EC2 (2 Amazon Linux 2023 + 2 Windows Server 2022) ở 2 Availability Zone, LabInstanceProfile, Session Manager, Fleet Manager, Run Command.
- Vẽ thêm sơ đồ chuỗi kết nối IAM Role / Instance Profile ↔ Systems Manager ↔ Session Manager và Fleet Manager.
- Cập nhật tài liệu thiết kế `docs/architecture/architecture-design.md`: bảng thành phần, quyết định thiết kế bổ sung của Tuần 2, mục bảo mật.

**Minh chứng sơ đồ kiến trúc (commit):** (https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/7ea4156be5523b0e82e06d4475f18a26d82bed7d)

## 2. Dựng VPC và 4 EC2 bằng CloudFormation

- Dùng lại VPC `fleetlab-vpc` (10.20.0.0/16) của Tuần 1: 2 public subnet ở 2 AZ, Internet Gateway, S3 Gateway Endpoint, Security Group không có rule inbound.
- Template `iac/fleet.yaml`: 2 EC2 Amazon Linux 2023 (`t3.micro`) và 2 EC2 Windows Server 2022 (`t3.medium`), mỗi loại một máy trên mỗi AZ; AMI lấy qua SSM Parameter công khai; EBS gp3; IMDSv2 bắt buộc; tag Project, Owner, Environment, Role, OS, Patch Group.
- Script `06_deploy_fleet.sh`: kiểm tra stack nền tảng, validate và deploy stack `ssmfleet-fleet`, chờ cả 4 máy lên Online trên Systems Manager.
- Triển khai thành công trên AWS CloudShell: 6 PASS, 0 FAIL; 4/4 managed node Online sau 22 giây.

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/ce2d24f2b7ae3024442df73475f7a46371c6d2ec

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/74610a72f06915c8884b9295044a18f705507181

## 3. Cấu hình IAM Role / Instance Profile kết nối Systems Manager

- Learner Lab không cho tạo IAM user/role nên gắn `LabInstanceProfile` (chứa `LabRole`) cho cả 4 EC2 ngay trong template (thuộc tính `IamInstanceProfile`).
- Script `07_verify_iam_ssm.sh`: kiểm tra instance profile → LabRole, trust policy `ec2.amazonaws.com`, quyền `ssm` / `ssmmessages` / `ec2messages` của LabRole, từng EC2 đã gắn instance profile và bật IMDSv2, 4 node đã đăng ký Online.
- Chạy kiểm tra trên CloudShell và đối chiếu trên Console (EC2 → Security → IAM Role).

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/974153d7dad10d510b8bc367194588fb019096f6

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/c9153b57dd632199fe488889fb11c615795db5aa

## 4. Kiểm tra Session Manager

- Script `08_check_session_manager.sh`: `get-connection-status` từng máy, mở phiên không tương tác bằng `AWS-StartNonInteractiveCommand`, liệt kê lịch sử phiên.
- Mở phiên shell trên Console vào một máy Linux và một máy Windows (PowerShell) mà không cần SSH/RDP; Security Group vẫn không có rule inbound.
- Lần chạy đầu script báo 4 PASS, 2 FAIL; chạy lại thì cả 4 máy connected và phiên chạy lệnh thành công (xem mục Sự cố).

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/b47110960239862022d608b43942f51efe70d8af

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/f5694e66c33b221eed77e12472b82bcc7859f6c3

## 5. Kiểm tra Fleet Manager

- Script `09_check_fleet_manager.sh`: đọc cùng nguồn dữ liệu với Fleet Manager (`describe-instance-information`, `describe-instance-properties`), đối chiếu 4 node Online, 2 Linux + 2 Windows, loại EC2Instance (5 PASS, 0 FAIL).
- Trên Console: Systems Manager → Fleet Manager → Managed nodes, xem Node details (hệ điều hành, phiên bản SSM Agent, IP, tag).

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/fbd47e6736c6960d8e769b795a2e9c8df0ff4fe1

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/8e67d525d7380ae208b70357755c5c4e32df87e8

## 6. Chạy lệnh hàng loạt bằng Run Command theo tag

- Script `10_run_command_by_tag.sh`: `AWS-RunShellScript` cho tag `OS=Linux` và `AWS-RunPowerShellScript` cho tag `OS=Windows`, có `MaxConcurrency` và `MaxErrors`.
- Lệnh chỉ đọc thông tin (hostname, hệ điều hành, SSM Agent, dung lượng đĩa, IMDSv1 bị chặn); output ghi về S3 (`run-command-output/week2/`) và CloudWatch Logs (`/fleetlab/run-command`).
- Kết quả: 2/2 máy Linux và 2/2 máy Windows `Success` (3 PASS, 0 FAIL).

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/5f20e8b995a4240a8dbfd88e1de24204b60d14e2

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/c70ad128ed6ca15e23eee6e3e8df422a52c6a5b3

## 7. Kiểm tra tổng thể và kiểm soát chi phí

- Script `12_verify_week2.sh`: kiểm tra PASS/FAIL số lượng EC2, tag, IMDSv2, instance profile, Security Group 0 inbound, EBS gp3, node Online và các giới hạn của đề tài (≤ 9 instance, ≤ 32 vCPU).
- Script `11_fleet_power.sh` (status | stop | start): dừng fleet cuối buổi (`stop`: 4 EC2 stopped, 0 EC2 đang chạy); cập nhật `05_cleanup_foundation.sh` để xóa thêm stack fleet.

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/64c268933367f5045f8dd020258c3803d25ccb5e

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/bcca7d7d015c0a9df10ae4df25a12e838e5ccc2f

## 8. Tài liệu, worklog và báo cáo tuần 2

- Cập nhật README, roadmap, quy chuẩn tag, tài liệu nghiên cứu, câu hỏi ôn vấn đáp.
- Viết worklog tuần 2, khai báo AI và báo cáo Word.

**Commit tài liệu:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/5702e408ab4e5f912ba9dc5157360ac75b544586

## Số giờ thực hiện

| Ngày | Mã việc | Số giờ | Nội dung |
| :-: | :-: | :-: | --- |
| 15/12 | W2-01 | 1 | Hoàn thiện sơ đồ kiến trúc v2 và cập nhật tài liệu thiết kế |
| 16/12 | W2-02 | 2 | Đọc template `fleet.yaml`; triển khai stack 4 EC2 bằng `06_deploy_fleet.sh`; chụp minh chứng |
| 16/12 | W2-03 | 2 | Kiểm tra IAM Role / Instance Profile bằng `07_verify_iam_ssm.sh`; chụp minh chứng |
| 17/12 | W2-04 | 2 | Kiểm tra Session Manager (script 08 và Console Linux/Windows); chụp minh chứng |
| 17/12 | W2-05 | 2 | Kiểm tra Fleet Manager (script 09 và Console); chụp minh chứng |
| 17/12 | W2-06 | 2 | Run Command theo tag bằng `10_run_command_by_tag.sh`; chụp minh chứng |
| 18/12 | W2-07 | 1 | Chạy `12_verify_week2.sh`; stop fleet cuối buổi; kiểm tra chi phí |
| 18/12 | W2-08 | 1 | Viết worklog, báo cáo, commit và push Git |
| | | **13** | **Tổng (yêu cầu ≥ 8 giờ/tuần)** |

## Sự cố gặp phải và cách xử lý

| Sự cố | Nguyên nhân | Cách xử lý |
| --- | --- | --- |
| Lần chạy đầu `08_check_session_manager.sh` báo 4 PASS, 2 FAIL: `start-session` thất bại trên 2 máy Linux; 2 máy Windows báo WARN (không chạy được từ CLI) | Chưa xác định rõ nguyên nhân từ log; phần kiểm tra trạng thái kết nối của cả 4 máy vẫn `connected` | Chạy lại script (lần sau các phiên chạy lệnh thành công) và mở shell Linux/PowerShell Windows trực tiếp trên Console Session Manager làm minh chứng chính |
| Phiên Linux của script 08 in `exec: "hostname;": executable file not found in $PATH` nhưng script vẫn báo PASS | Lệnh `hostname; grep …; whoami` được truyền dạng một chuỗi nên không chạy qua shell; script chỉ kiểm tra việc phiên mở/đóng thành công | Dùng Console Session Manager (Hình 10) chạy `hostname`, `whoami` trên Linux để xác nhận; ghi nhận hạn chế của script |

## Kế hoạch tuần 3

- Viết custom SSM Document (schema 2.2) áp cấu hình chuẩn cho Linux và Windows, đọc giá trị mong muốn từ Parameter Store.
- Tạo State Manager association theo lịch, nhắm theo tag, kiểm tra compliance (COMPLIANT / NON_COMPLIANT).
- Chạy Patch Manager: patch baseline + tag Patch Group, Scan và xem patch compliance; Install có kiểm soát ở cuối tuần.
- Tích hợp giám sát: output Run Command → S3/CloudWatch, alarm và dashboard CloudWatch; đưa EC2 + SSM vào IaC.

## Khai báo sử dụng AI

Có dùng AI hỗ trợ: Claude (Anthropic), model Claude Sonnet 5.5 – sinh bản nháp sơ đồ, template CloudFormation, các script 06–12 và tài liệu (các commit “mã nguồn ban đầu do AI tạo”). Chi tiết: https://github.com/huyqt0602/cloud-ssm-fleet-management/blob/main/docs/worklogs/week-02-ai-declaration.md

Em đã tự triển khai, chạy và kiểm thử mọi tài nguyên trên tài khoản AWS Academy Learner Lab của mình và có thể giải thích từng cấu hình, đoạn mã khi vấn đáp.
