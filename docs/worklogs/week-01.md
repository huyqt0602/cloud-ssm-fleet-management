<!--
HƯỚNG DẪN: Đây là nội dung dán vào ô "Nội dung (hỗ trợ Markdown)" của form nộp báo cáo tuần.
Các chỗ có [ ... ] là thông tin THỰC TẾ bạn phải tự điền/sửa (ngày, giờ, link commit, chi phí, sự cố gặp phải).
Số giờ và ngày bên dưới là KẾ HOẠCH gợi ý (tổng 8.5h) - hãy sửa cho đúng với thời gian bạn thực sự làm.
Xóa toàn bộ khối chú thích này trước khi nộp.
-->

# BÁO CÁO TUẦN 1 – Bulk Server Configuration Management with Systems Manager

- **Học phần:** Điện toán đám mây – đợt 2, HK1 2026–2027
- **GVHD:** Huỳnh Xuân Phụng
- **Sinh viên:** {{STUDENT_NAME}} – MSSV {{MSSV}} (làm cá nhân)
- **Nhóm đề tài:** DevOps & IaC
- **Môi trường:** AWS Academy Learner Lab · Region `us-east-1` · dùng `LabRole` / `LabInstanceProfile`
- **Repo Git:** https://github.com/{{GITHUB_USER}}/cloud-ssm-fleet-management
- **Tuần:** 1 / 4 · **Thời gian:** [dd/mm/2026] – [dd/mm/2026]

## 1. Mục tiêu tuần 1 (theo đề cương)

> Study the services, design the architecture, draw the diagram, set up the foundation (VPC/IAM LabRole/S3…), and apply tags.

| Mục tiêu | Kết quả | Trạng thái |
| --- | --- | --- |
| Nghiên cứu dịch vụ | Tài liệu nghiên cứu SSM (Run Command, State Manager, Patch Manager, Documents, Parameter Store), EC2, VPC, S3, CloudWatch, IAM Learner Lab | Hoàn thành |
| Thiết kế kiến trúc | Tài liệu thiết kế + bảng thành phần + quyết định thiết kế + ước tính chi phí | Hoàn thành |
| Vẽ sơ đồ | Sơ đồ kiến trúc tổng thể và sơ đồ luồng Run Command | Hoàn thành |
| Dựng nền tảng (VPC / IAM LabRole / S3…) | CloudFormation: VPC, 2 subnet, IGW, SG (0 inbound), S3 Gateway Endpoint, S3 bucket, 2 Log Group, 4 SSM Parameter; xác thực `LabRole`/`LabInstanceProfile` | [Hoàn thành / ghi rõ phần chưa xong] |
| Gắn tag | 3 tag `Project`, `Owner`, `Environment` trên mọi tài nguyên + script kiểm tra tự động | [Hoàn thành] |

## 2. Công việc đã làm và số giờ

| Ngày | Số giờ | Nội dung | Sản phẩm / minh chứng |
| --- | :---: | --- | --- |
| [dd/mm] | 2.5 | Đọc tài liệu AWS Systems Manager; tìm hiểu managed node, Run Command (targets theo tag, MaxConcurrency/MaxErrors), State Manager (association, compliance), Patch Manager (baseline, Patch Group, Scan/Install), Parameter Store | `docs/research/aws-services-study.md` |
| [dd/mm] | 2.0 | Phân tích ràng buộc Learner Lab; thiết kế mạng (VPC, subnet, SG 0 inbound, không dùng NAT), thiết kế S3/CloudWatch; vẽ sơ đồ kiến trúc và sơ đồ luồng | `docs/architecture/architecture-design.md`, `docs/architecture/diagrams/` |
| [dd/mm] | 2.0 | Viết template CloudFormation `foundation.yaml`; chuẩn hóa tag/đặt tên; viết script triển khai, kiểm tra, dọn dẹp; chạy `cfn-lint` | `iac/foundation.yaml`, `scripts/`, `docs/guidelines/tagging-standards.md` |
| [dd/mm] | 1.5 | Triển khai trên Learner Lab, chạy `03_verify_foundation.sh`, smoke test SSM (1 EC2 nhận Run Command không SSH), chụp minh chứng, terminate EC2 | `evidence/week1/` |
| [dd/mm] | 0.5 | Viết worklog, commit & push Git | commit [`<hash>`](https://github.com/{{GITHUB_USER}}/cloud-ssm-fleet-management/commits/main) |
| | **8.5** | **Tổng (yêu cầu ≥ 8.0 giờ/tuần)** | |

## 3. Kiến trúc đã thiết kế

![Kiến trúc](https://github.com/{{GITHUB_USER}}/cloud-ssm-fleet-management/blob/main/docs/architecture/diagrams/architecture.png?raw=true)

- SSM Agent trên EC2 **chủ động kết nối ra** SSM qua HTTPS 443 → Security Group **không có inbound** (không SSH/RDP).
- Chọn máy theo **tag** `Project=SSMFleet`; fleet 2 Amazon Linux 2023 + 2 Windows (Tuần 2).
- Public subnet + IGW thay NAT Gateway/Interface Endpoint để tiết kiệm ngân sách Lab.
- Output Run Command → S3 (`run-command-output/`) và CloudWatch Logs; cấu hình mong muốn lưu ở Parameter Store (`/fleetlab/dev/*`).

## 4. Nền tảng đã dựng (IaC)

| Tài nguyên | Chi tiết |
| --- | --- |
| VPC `fleetlab-vpc` | `10.20.0.0/16`, DNS hostnames bật |
| Subnet | `fleetlab-public-a` (`10.20.1.0/24`), `fleetlab-public-b` (`10.20.2.0/24`), 2 AZ |
| IGW + route table | `0.0.0.0/0 → IGW` |
| S3 Gateway Endpoint | miễn phí |
| Security Group `fleetlab-fleet-sg` | **0 inbound**, outbound 443 và 80 |
| S3 `fleetlab-{{MSSV}}-<AccountId>` | SSE-S3, Block Public Access, chỉ TLS, lifecycle 30 ngày, 5 prefix |
| CloudWatch Log Groups | `/fleetlab/run-command`, `/fleetlab/patch-manager` (7 ngày) |
| Parameter Store | `/fleetlab/dev/app/motd`, `.../app/log-level`, `.../s3/artifact-bucket`, `.../cloudwatch/run-command-log-group` |
| IAM | dùng `LabRole` / `LabInstanceProfile` có sẵn – **không tạo IAM user/role** |

**Gắn tag:** `Project=SSMFleet`, `Owner={{MSSV}}`, `Environment=Development` – gắn trong template, ở mức stack và trên object S3; script `03_verify_foundation.sh` đọc lại và so khớp ([x]/[y] kiểm tra PASS – điền kết quả thật).

## 5. Tuân thủ yêu cầu đề tài

| Yêu cầu | Trạng thái |
| --- | --- |
| Region `us-east-1` | Đạt (script chặn region khác) |
| Dùng LabRole/LabInstanceProfile, không tạo IAM | Đạt (template không có `AWS::IAM::*`) |
| ≤ 4 EC2 nhỏ, ≤ 9 instance, ≤ 32 vCPU, EBS ≤ 100 GB | Tuần 1 chạy tối đa 1 EC2 `t3.micro` (smoke test, đã terminate) |
| Tag Project/Owner trên tài nguyên | Đạt |
| Dừng/xóa tài nguyên sau mỗi buổi | Đạt – [xác nhận: không còn EC2 chạy] |
| Bằng chứng có Account ID, Region, thời gian | Đạt – ảnh trong `evidence/week1/` |
| Chi phí tuần 1 | [$0.xx – lấy từ Billing] |

## 6. Khó khăn / sự cố

| Sự cố | Nguyên nhân | Cách xử lý |
| --- | --- | --- |
| Template ban đầu đặt tên Parameter `/ssmfleet/...` bị `cfn-lint` cảnh báo | Tên Parameter Store **không được bắt đầu bằng `aws` hoặc `ssm`** | Đổi tiền tố tài nguyên sang `fleetlab` |
| [Điền sự cố thật gặp khi triển khai trên Learner Lab, nếu có] | | |

## 7. Kế hoạch tuần 2

- Khởi chạy fleet 4 EC2 (2 AL2023 + 2 Windows) vào hạ tầng đã có, gắn tag `Project`, `Owner`, `Patch Group`.
- Viết **custom SSM Document**; chạy Run Command trên Linux và Windows theo tag.
- Tạo **State Manager association** (lịch chạy) và đọc cấu hình từ Parameter Store.
- Chạy **Patch Manager** (Scan) và kiểm tra patch compliance.

## 8. Khai báo sử dụng AI

Có dùng AI hỗ trợ. Chi tiết từng công cụ được khai báo ở phần "Khai báo từng công cụ AI" của form (nội dung tương ứng nằm trong `docs/worklogs/week-01-ai-declaration.md`).
Tôi đã tự triển khai và chạy mọi tài nguyên trên Learner Lab và có thể giải thích từng cấu hình khi vấn đáp.
