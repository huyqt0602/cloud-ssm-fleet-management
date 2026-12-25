# KẾ HOẠCH 4 TUẦN

Đề tài: **Bulk Server Configuration Management with Systems Manager** · Sinh viên: Trương Quang Huy (24110229) · GVHD: Huỳnh Xuân Phụng

Yêu cầu: tối thiểu **8 giờ/tuần**; mỗi tuần nộp worklog; Learner Lab `us-east-1`; ≤ 4 EC2 nhỏ.

| Tuần | Trọng tâm (theo đề cương) | Việc cụ thể | Sản phẩm / minh chứng |
| :---: | --- | --- | --- |
| **1** | Nghiên cứu dịch vụ, thiết kế kiến trúc, vẽ sơ đồ, dựng nền tảng (VPC/IAM LabRole/S3…), gắn tag | Nghiên cứu SSM/EC2/VPC/S3/CloudWatch; sơ đồ; `iac/foundation.yaml`; scripts; tag; smoke test | `docs/research`, `docs/architecture`, `iac/`, `scripts/`, `evidence/week1/` |
| **2** | Triển khai chức năng lõi trên AWS, kiểm thử từng thành phần (theo nhận xét GVHD) | Hoàn thiện sơ đồ kiến trúc; dựng VPC + 4 EC2 (2 AL2023 + 2 Windows); IAM Role/Instance Profile kết nối Systems Manager; kiểm tra Session Manager và Fleet Manager; Run Command theo tag | `iac/fleet.yaml`, scripts 06–12, `evidence/week2/`, báo cáo nêu số giờ + link commit từng phần |
| **3** | Tích hợp, bảo mật, giám sát (CloudWatch), tự động hóa/IaC | **Chuyển từ Tuần 2:** custom SSM Document; State Manager association; Patch baseline + Patch Group, Scan. Output → S3 + CloudWatch; alarm/dashboard; Patch Install có kiểm soát (maintenance window); đưa EC2 + SSM vào IaC; rà soát bảo mật | Dashboard, alarm, compliance report, template mở rộng |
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

## Checklist nghiệm thu Tuần 2

- [ ] Sơ đồ kiến trúc v2 + sơ đồ IAM-SSM (commit `[W2-01-src]`)
- [ ] `iac/fleet.yaml` qua `cfn-lint`, stack `ssmfleet-fleet` CREATE_COMPLETE, 4 node Online
- [ ] `07_verify_iam_ssm.sh`: 4 EC2 gắn `LabInstanceProfile`, IMDSv2, node Online
- [ ] Session Manager: phiên Linux + Windows trên Console, không SSH/RDP
- [ ] Fleet Manager: 4 managed node, node details
- [ ] Run Command theo tag OS: 2 Linux + 2 Windows `Success`
- [ ] `12_verify_week2.sh` toàn PASS; fleet đã `stop` cuối buổi
- [ ] Ảnh trong `evidence/week2/`, mỗi phần việc một commit `[W2-0X-evidence]`
- [ ] Báo cáo nêu **số giờ** (≥ 8) và **link commit từng phần việc**


## Checklist nghiệm thu Tuần 3

- [x] SSM Document schema 2.2 đọc Parameter Store, 2 association theo lịch và theo tag
- [x] Compliance: COMPLIANT → NON_COMPLIANT → COMPLIANT
- [x] Patch baseline + Patch Group; Scan và Install có kiểm soát (canary)
- [x] Output S3/CloudWatch, alarm và dashboard; EC2 + SSM trong IaC
- [x] Tìm nguyên nhân và sửa script 08
- [x] `18_verify_week3.sh` toàn PASS
- [x] Ảnh và mã nguồn đã commit theo từng phần `[W3-0X-...]`
- [x] Báo cáo có link commit từng phần việc
