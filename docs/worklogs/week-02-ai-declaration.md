# KHAI BÁO SỬ DỤNG AI – TUẦN 2

Nội dung dùng để điền vào phần "Khai báo từng công cụ AI đã dùng" của form nộp báo cáo tuần 2.
GVHD sẽ đối chiếu với lịch sử commit và vấn đáp: chỉ ghi **những gì em thực sự đã làm**.

---

## Công cụ AI #1

**Công cụ AI:** Claude (Anthropic)

**Phiên bản / model:** Claude Sonnet 5.5 (`claude-sonnet-5-5`)

**Prompt đã dùng:**

```
Dựa trên nhận xét của thầy về báo cáo tuần 1, hãy làm báo cáo tuần 2 và chỉnh lại project:
hoàn thiện sơ đồ kiến trúc, dựng VPC và EC2, cấu hình IAM Role/Instance Profile kết nối Systems Manager,
kiểm tra Session Manager và Fleet Manager; nêu số giờ; mỗi phần việc commit riêng vào repo và nêu link trong báo cáo.
Hướng dẫn cách chạy và các chỗ cần điền.
```

**Nội dung AI tạo ra:**

```
- Sơ đồ kiến trúc v2 và sơ đồ IAM-SSM (docs/architecture/diagrams/), cập nhật architecture-design.md.
- Template iac/fleet.yaml (4 EC2: 2 AL2023 + 2 Windows, LabInstanceProfile, IMDSv2, tag) + scripts/06_deploy_fleet.sh + hàm dùng chung trong lib.sh.
- Các script bash 07–12: kiểm tra IAM/Instance Profile ↔ SSM, Session Manager, Fleet Manager, Run Command theo tag, dừng/bật fleet, kiểm tra tổng thể; cập nhật 05_cleanup_foundation.sh.
- Bản nháp tài liệu (README, roadmap), worklog và báo cáo tuần 2 (Word).
```

**Phần bạn đã sửa / hoàn thiện:**

```
- Tự triển khai stack ssmfleet-fleet trên Learner Lab của tôi (tài khoản 471112863410, us-east-1) bằng 06_deploy_fleet.sh: 6 PASS, 0 FAIL, 4 EC2 running, 4 node Online sau 22 giây.
- Chạy 07_verify_iam_ssm.sh, 08_check_session_manager.sh (lần đầu 4 PASS 2 FAIL, chạy lại thì các phiên chạy lệnh thành công), 09_check_fleet_manager.sh (5 PASS, 0 FAIL), 10_run_command_by_tag.sh (Linux 2/2, Windows 2/2 Success; 3 PASS, 0 FAIL) và 11_fleet_power.sh stop (4 EC2 stopped).
- Tự mở phiên Session Manager trên Console vào máy Linux và Windows, xem Fleet Manager và Node details; tự chụp ảnh minh chứng trên CloudShell và Console (lưu trong evidence/week2/).
- Ghi lại sự cố thực tế, điền số giờ, thông tin cá nhân; chỉnh sửa nội dung báo cáo và commit riêng từng phần việc lên GitHub.
```
