# Bulk Server Configuration Management with AWS Systems Manager

Dự án môn **Điện toán đám mây** – đợt 2, HK1 2026–2027 · Nhóm đề tài: **DevOps & IaC**
**GVHD:** TS. Huỳnh Xuân Phụng · **Sinh viên:** Trương Quang Huy – MSSV 24110229 (làm cá nhân)
**Môi trường:** AWS Academy Learner Lab · Region `us-east-1` · `LabRole` / `LabInstanceProfile`

> Thực hành quản lý một đội server **không cần SSH/RDP**: chạy lệnh từ xa (Run Command), duy trì cấu hình mong muốn (State Manager) và vá hệ điều hành (Patch Manager).

## 1. Sản phẩm dự kiến

- 4 EC2 (2 Amazon Linux 2023 + 2 Windows Server) được quản lý bởi SSM
- Custom SSM Document · State Manager association
- Patch baseline + báo cáo compliance · Parameter Store cho cấu hình

## 2. Tiến độ

| Tuần | Nội dung | Trạng thái |
| :-: | --- | :-: |
| 1 | Nghiên cứu dịch vụ, thiết kế kiến trúc, sơ đồ, nền tảng (VPC / LabRole / S3…), gắn tag | **Đã làm** |
| 2 | Hoàn thiện sơ đồ, dựng 4 EC2, IAM Role/Instance Profile ↔ SSM, kiểm tra Session Manager & Fleet Manager, Run Command theo tag | **Đã làm** – xem [báo cáo tuần 2](docs/worklogs/week-02.md) và [minh chứng](evidence/week2/) |
| 3 | Custom SSM Document, State Manager, Patch Manager (Scan), giám sát, IaC | Kế hoạch |
| 4 | Kiểm thử tổng thể, tối ưu chi phí, dọn dẹp, báo cáo, demo | Kế hoạch |

Chi tiết: [docs/plans/roadmap.md](docs/plans/roadmap.md)

## 3. Kiến trúc

![Kiến trúc](docs/architecture/diagrams/architecture.png)

Xem [thiết kế chi tiết](docs/architecture/architecture-design.md) và [luồng Run Command](docs/architecture/diagrams/workflow.png).

## 4. Cấu trúc thư mục

```text
cloud-ssm-fleet-management/
├── iac/
│   ├── foundation.yaml                # Tuần 1 – CloudFormation: VPC, subnet, IGW, SG, S3, Log Group, Parameter Store
│   └── fleet.yaml                     # Tuần 2 – CloudFormation: 4 EC2 (2 AL2023 + 2 Windows) + LabInstanceProfile
├── scripts/                           # Chạy trong AWS CloudShell
│   ├── lib.sh                         # Hàm dùng chung (đọc config, banner bằng chứng, tag)
│   ├── 00_init_student_info.sh        # Điền tên/MSSV vào tài liệu + tạo config.env (chạy 1 lần)
│   ├── 01_check_prereqs.sh            # Kiểm tra LabRole, LabInstanceProfile, SSM, số EC2
│   ├── 02_deploy_foundation.sh        # Triển khai nền tảng bằng CloudFormation
│   ├── 03_verify_foundation.sh        # Kiểm tra cấu hình + 3 tag (PASS/FAIL)
│   ├── 04_smoke_test_ssm.sh           # (Tùy chọn) 1 EC2 nhận Run Command không SSH rồi tự terminate
│   ├── 05_cleanup_foundation.sh       # Dọn dẹp sạch (fleet, EC2, S3, stack)
│   ├── 06_deploy_fleet.sh             # Tuần 2: dựng 4 EC2, chờ node Online
│   ├── 07_verify_iam_ssm.sh           # Tuần 2: IAM Role/Instance Profile ↔ Systems Manager
│   ├── 08_check_session_manager.sh    # Tuần 2: Session Manager (không SSH/RDP)
│   ├── 09_check_fleet_manager.sh      # Tuần 2: Fleet Manager / managed node
│   ├── 10_run_command_by_tag.sh       # Tuần 2: Run Command theo tag OS
│   ├── 11_fleet_power.sh              # Tuần 2: stop | start | status fleet (kiểm soát chi phí)
│   ├── 12_verify_week2.sh             # Tuần 2: kiểm tra tổng PASS/FAIL
├── docs/
│   ├── research/aws-services-study.md # Nghiên cứu dịch vụ
│   ├── architecture/                  # Thiết kế + sơ đồ
│   ├── guidelines/tagging-standards.md# Quy chuẩn tag & đặt tên
│   ├── plans/roadmap.md               # Kế hoạch 4 tuần + checklist
│   ├── study/oral-exam-notes.md       # Câu hỏi vấn đáp tự ôn
│   ├── Bao cao tuan 1 - SSM Fleet.docx, Bao cao tuan 2 - SSM Fleet.docx   # Báo cáo Word nộp cho GVHD
│   └── worklogs/                      # Worklog theo tuần (số giờ, sự cố) + khai báo AI
├── evidence/week1/, evidence/week2/   # Ảnh minh chứng (Account ID, Region, giờ)
├── config.env.example
└── README.md
```

## 5. Tag bắt buộc

| Key | Value |
| --- | --- |
| `Project` | `SSMFleet` |
| `Owner` | `24110229` |
| `Environment` | `Development` |

Chi tiết: [docs/guidelines/tagging-standards.md](docs/guidelines/tagging-standards.md)

## 6. Chạy nền tảng Tuần 1 (trong AWS CloudShell)

```bash
# 0) Lấy code
git clone https://github.com/<github-user-cua-ban>/cloud-ssm-fleet-management.git
cd cloud-ssm-fleet-management

# 1) Điền thông tin cá nhân một lần 
./scripts/00_init_student_info.sh "Trương Quang Huy" 24110229 huyqt0602

# 2) Kiểm tra điều kiện Learner Lab  → chụp ảnh
./scripts/01_check_prereqs.sh

# 3) Triển khai nền tảng             → chụp ảnh
./scripts/02_deploy_foundation.sh

# 4) Kiểm tra PASS/FAIL + tag        → chụp ảnh
./scripts/03_verify_foundation.sh

# 5) (Tùy chọn) smoke test ~5 phút   → chụp ảnh
./scripts/04_smoke_test_ssm.sh
```

Kiểm tra tĩnh template trước khi deploy (trên máy cá nhân): `pip install cfn-lint && cfn-lint iac/foundation.yaml`

### Dọn dẹp (cuối đợt hoặc khi muốn làm lại)

```bash
./scripts/05_cleanup_foundation.sh
```

> Hạ tầng nền tảng gần như **không tốn phí**; chi phí chủ yếu đến từ EC2 ở Tuần 2 → luôn stop/terminate sau mỗi buổi.

## 6b. Chạy Tuần 2 (trong AWS CloudShell, fleet đã có nền tảng Tuần 1)

```bash
./scripts/06_deploy_fleet.sh          # 4 EC2 + chờ Online (Windows 5-10 phút)
./scripts/07_verify_iam_ssm.sh        # IAM Role / Instance Profile ↔ Systems Manager
./scripts/08_check_session_manager.sh # Session Manager
./scripts/09_check_fleet_manager.sh   # Fleet Manager
./scripts/10_run_command_by_tag.sh    # Run Command theo tag
./scripts/12_verify_week2.sh          # kiểm tra tổng PASS/FAIL
./scripts/11_fleet_power.sh stop      # CUỐI MỖI BUỔI: dừng 4 EC2
```

Báo cáo, số giờ và minh chứng Tuần 2: [docs/worklogs/week-02.md](docs/worklogs/week-02.md).

## 7. Làm việc với Git

```bash
git init -b main
git add .gitignore README.md config.env.example iac docs scripts evidence
git commit -m "docs: nghiên cứu dịch vụ và thiết kế kiến trúc tuần 1"
git remote add origin https://github.com/huyqt0602/cloud-ssm-fleet-management.git
git push -u origin main
```

Từ Tuần 2, **mỗi phần việc commit riêng** với tiền tố `[W2-0X-src|edit|evidence]` để báo cáo nêu link commit. Nên **commit nhỏ, đều, theo từng việc** (nghiên cứu → thiết kế → IaC → scripts → minh chứng → worklog) và push trong tuần làm việc; `config.env` đã nằm trong `.gitignore` nên không bị đẩy lên.

## 8. Tuân thủ ràng buộc đề tài

Region `us-east-1`/`us-west-2` · chỉ `LabRole`/`LabInstanceProfile` (không tạo IAM) · EC2 nano→large, ≤ 9 instance, ≤ 32 vCPU · EBS ≤ 100 GB gp2/gp3 · tag Project/Owner · stop/xóa sau mỗi buổi · báo cáo chi phí cuối đợt · bằng chứng có Account ID, Region, thời gian. Bảng đối chiếu: [aws-services-study.md §9](docs/research/aws-services-study.md).

## 9. Khai báo sử dụng AI

Có dùng LLM/AI hỗ trợ (tham khảo, sinh nháp tài liệu/code/script). Mọi tài nguyên được tự triển khai và chạy trên Learner Lab; xem [Tuần 1](docs/worklogs/week-01-ai-declaration.md) và [Tuần 2](docs/worklogs/week-02-ai-declaration.md).
