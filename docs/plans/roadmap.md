# KẾ HOẠCH 4 TUẦN

Đề tài: **Bulk Server Configuration Management with Systems Manager** · Sinh viên: Trương Quang Huy (24110229) · GVHD: Huỳnh Xuân Phụng

Yêu cầu: tối thiểu **8 giờ/tuần**; mỗi tuần nộp worklog; Learner Lab `us-east-1`; ≤ 4 EC2 nhỏ.

| Tuần | Trọng tâm (theo đề cương) | Việc cụ thể | Sản phẩm / minh chứng |
| :---: | --- | --- | --- |
| **1** | Nghiên cứu dịch vụ, thiết kế kiến trúc, vẽ sơ đồ, dựng nền tảng (VPC/IAM LabRole/S3…), gắn tag | Nghiên cứu SSM/EC2/VPC/S3/CloudWatch; sơ đồ; `iac/foundation.yaml`; scripts; tag; smoke test | `docs/research`, `docs/architecture`, `iac/`, `scripts/`, `evidence/week1/` |
| **2** | Triển khai chức năng lõi trên AWS, kiểm thử từng thành phần | Khởi chạy 4 EC2 (2 AL2023 + 2 Windows); custom SSM Document; Run Command theo tag; State Manager association; Patch baseline + Patch Group, chạy Scan | Fleet *Online*; kết quả Run Command; association compliance; ảnh Console/CLI |
| **3** | Tích hợp, bảo mật, giám sát (CloudWatch), tự động hóa/IaC | Output → S3 + CloudWatch; alarm/dashboard; Patch Install có kiểm soát (maintenance window); đưa EC2 + SSM vào IaC; rà soát bảo mật | Dashboard, alarm, compliance report, template mở rộng |
| **4** | Kiểm thử tổng thể, tối ưu chi phí, dọn dẹp, báo cáo, demo | Kịch bản E2E; bảng chi phí thực tế; `05_cleanup_foundation.sh`; báo cáo cuối; video ≤ 10 phút | Báo cáo, sơ đồ, video demo, ảnh dọn dẹp |

## Quy trình mỗi buổi làm việc

1. `./scripts/01_check_prereqs.sh`
2. Làm việc, **commit nhỏ và đều** (xem hướng dẫn Git trong README).
3. Cuối buổi: stop/terminate EC2, kiểm tra Billing, chụp ảnh có Account ID + Region + giờ.
4. Ghi worklog trong ngày (không để dồn cuối tuần).

## Checklist nghiệm thu Tuần 1

- [ ] Tài liệu nghiên cứu dịch vụ
- [ ] Tài liệu thiết kế + sơ đồ kiến trúc (2 hình)
- [ ] `iac/foundation.yaml` qua `cfn-lint`, triển khai thành công
- [ ] `03_verify_foundation.sh`: toàn bộ PASS
- [ ] 3 tag trên mọi tài nguyên (script verify + ảnh Tag Editor/Resource Groups)
- [ ] Smoke test: 1 EC2 lên *Online* và nhận Run Command không SSH; đã terminate
- [ ] Ảnh minh chứng đủ Account ID, Region, giờ trong `evidence/week1/`
- [ ] Worklog tuần 1 + khai báo AI, đã push lên Git
