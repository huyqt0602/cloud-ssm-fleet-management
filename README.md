# Bulk Server Configuration Management with AWS Systems Manager

Dự án môn **Điện toán đám mây** – đợt 2, HK1 2026–2027 · Nhóm đề tài: **DevOps & IaC**
**GVHD:** TS. Huỳnh Xuân Phụng · **Sinh viên:** Trương Quang Huy – MSSV 24110229 (làm cá nhân)
**Môi trường:** AWS Academy Learner Lab · Region `us-east-1` · `LabRole` / `LabInstanceProfile`

> Thực hành quản lý một đội server **không cần SSH/RDP**: chạy lệnh từ xa (Run Command), duy trì cấu hình mong muốn (State Manager) và vá hệ điều hành (Patch Manager).

## 1. Sản phẩm dự kiến

- 4 EC2 (2 Amazon Linux 2023 + 2 Windows Server) được quản lý bởi SSM
- Custom SSM Document · State Manager association
- Patch baseline + báo cáo compliance · Parameter Store cho cấu hình
- CloudWatch alarm + dashboard · toàn bộ hạ tầng khai báo bằng CloudFormation

## 2. Tiến độ

| Tuần | Nội dung                                                                                                                      |                                                               Trạng thái                                                               |
| :--: | ----------------------------------------------------------------------------------------------------------------------------- | :------------------------------------------------------------------------------------------------------------------------------------: |
|  1   | Nghiên cứu dịch vụ, thiết kế kiến trúc, sơ đồ, nền tảng (VPC / LabRole / S3…), gắn tag                                        |                                                               **Đã làm**                                                               |
|  2   | Hoàn thiện sơ đồ, dựng 4 EC2, IAM Role/Instance Profile ↔ SSM, kiểm tra Session Manager & Fleet Manager, Run Command theo tag |                      **Đã làm** – xem [báo cáo tuần 2](docs/worklogs/week-02.md) và [minh chứng](evidence/week2/)                      |
|  3   | Custom SSM Document, State Manager, Patch Manager (Scan, Install), giám sát, IaC, sửa script 08                               | **Đã làm** – xem [báo cáo tuần 3](docs/worklogs/week-03.md), [minh chứng](evidence/week3/) và [bảng commit](#kết-quả-và-commit-tuần-3) |
|  4   | Kiểm thử tổng thể, tối ưu chi phí, dọn dẹp, báo cáo, demo                                                                     |                                                                Kế hoạch                                                                |

Chi tiết: [docs/plans/roadmap.md](docs/plans/roadmap.md)

## 3. Kiến trúc

![Kiến trúc](docs/architecture/diagrams/architecture.png)

Xem [thiết kế chi tiết](docs/architecture/architecture-design.md) và [luồng Run Command](docs/architecture/diagrams/workflow.png).

## 4. Cấu trúc thư mục

```text
cloud-ssm-fleet-management/
├── iac/
│   ├── foundation.yaml                # Tuần 1 – CloudFormation: VPC, subnet, IGW, SG, S3, Log Group, Parameter Store
│   ├── fleet.yaml                     # Tuần 2 – CloudFormation: 4 EC2 (2 AL2023 + 2 Windows) + LabInstanceProfile
│   ├── config-standard.yaml           # Tuần 3 – SSM Document + 2 State Manager association
│   ├── patch.yaml                     # Tuần 3 – Patch baseline + Patch Group
│   └── monitoring.yaml                # Tuần 3 – CloudWatch alarm + dashboard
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
│   ├── lib3.sh                        # Hàm dùng chung của Tuần 3
│   ├── 13_deploy_config.sh            # Tuần 3: triển khai SSM Document + State Manager
│   ├── 14_compliance_demo.sh          # Tuần 3: COMPLIANT → NON_COMPLIANT → COMPLIANT
│   ├── 15_patch.sh                    # Tuần 3: deploy | scan | install canary/rest | report
│   ├── 16_monitoring.sh               # Tuần 3: deploy | test | status
│   ├── 17_diagnose_session.sh         # Tuần 3: đối chứng A/B lỗi Session Manager
│   └── 18_verify_week3.sh             # Tuần 3: kiểm tra tổng PASS/FAIL
├── docs/
│   ├── research/aws-services-study.md # Nghiên cứu dịch vụ
│   ├── architecture/                  # Thiết kế + sơ đồ
│   ├── guidelines/tagging-standards.md# Quy chuẩn tag & đặt tên
│   ├── plans/roadmap.md               # Kế hoạch 4 tuần + checklist
│   ├── study/oral-exam-notes.md       # Câu hỏi vấn đáp tự ôn
│   ├── Bao cao tuan 1 - SSM Fleet.docx, Bao cao tuan 2 - SSM Fleet.docx, Bao cao tuan 3 - SSM Fleet.docx   # Báo cáo Word nộp cho GVHD
│   └── worklogs/                      # Worklog theo tuần (số giờ, sự cố) + khai báo AI
├── evidence/week1/, week2/, week3/    # Ảnh minh chứng (Account ID, Region, giờ)
├── config.env.example
└── README.md
```

## 5. Tag bắt buộc

| Key           | Value         |
| ------------- | ------------- |
| `Project`     | `SSMFleet`    |
| `Owner`       | `24110229`    |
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

## 6c. Chạy Tuần 3 (AWS CloudShell, fleet đang chạy)

```bash
./scripts/11_fleet_power.sh start
./scripts/13_deploy_config.sh          # SSM Document + State Manager
./scripts/14_compliance_demo.sh        # chỉ chạy được ở phút 12–18 hoặc 42–48 của mỗi giờ
./scripts/15_patch.sh deploy           # rồi: scan | install canary | install rest | report
./scripts/16_monitoring.sh deploy      # rồi: test
./scripts/17_diagnose_session.sh       # chẩn đoán lỗi script 08 của Tuần 2
./scripts/08_check_session_manager.sh
./scripts/18_verify_week3.sh
./scripts/11_fleet_power.sh stop
```

`14_compliance_demo.sh` tránh lịch `rate(30 minutes)` đã quan sát (quanh phút :10 và :40). Nếu triển khai lại association thì mốc lịch có thể khác: đặt `SCHED_MINUTE=<phút>` hoặc `FORCE=1`.

### Kết quả và commit Tuần 3

| Mã việc | Phần việc                      | Kết quả                             |                                                      Mã nguồn                                                      |                                                     Chỉnh sửa                                                      |                                                     Minh chứng                                                     |
| :-----: | ------------------------------ | ----------------------------------- | :----------------------------------------------------------------------------------------------------------------: | :----------------------------------------------------------------------------------------------------------------: | :----------------------------------------------------------------------------------------------------------------: |
|  W3-01  | SSM Document + Parameter Store | `13`: 3 PASS, 0 FAIL                | [7dd354c](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/7dd354c943887dd6f71a82d399320a6086f5f63d) |                                                         –                                                          | [4be3c2f](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/4be3c2f492745079af75ed9d545f50a371dea96c) |
|  W3-02  | State Manager + compliance     | `14`: 3 PASS, 0 FAIL                | [d585fac](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/d585facfc6317825f6de8785b5cfa4ab42e0619c) | [8c1539c](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/8c1539c120a1e0f393b8936164d20260b84710fd) | [cc62993](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/cc62993384cdfa35e14a15632afdf6d7690d2c75) |
|  W3-03  | Patch Manager                  | Scan 4/4; Install 2 + 2 máy Success | [8e8156f](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/8e8156fc628f7fd553df3674fcb97d22a0b2fe8d) |                                                         –                                                          | [ad7ed42](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/ad7ed428a8a9fcad53a83ec9264f4b1f5ca156d8) |
|  W3-04  | CloudWatch alarm + dashboard   | 7 alarm; kiểm thử chuyển ALARM      | [040e89f](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/040e89f91ed3467e64959d80f8bb1b489c155ff6) |                                                         –                                                          | [59979b2](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/59979b2b381ffd98a6eb5b744efc12681ca676d2) |
|  W3-05  | Sửa script 08                  | `08`: 8 PASS, 0 FAIL                | [788b5be](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/788b5beeab7774fedd978a15390ebfe61ba9504a) |                                                         –                                                          | [2638700](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/263870092ad35ea88e209ff3ebc03455ae92706a) |
|  W3-06  | Kiểm tra tổng + chi phí        | `18`: 14 PASS, 0 FAIL               | [d275bf9](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/d275bf9fdc4ae161e29301936f0d77ff11a3e6f4) | [6a2e320](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/6a2e320703f5d727e0c777c29b42daad465004aa) | [90c5ec4](https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/90c5ec49d196d8d0dfceab1a327fecfb14e35b88) |
|  W3-07  | Tài liệu, worklog, báo cáo     |                                     |      https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/01a1614b519d335a6dcc29e1f5cd64ecbd1f671e       |
|         |                                |

Chi phí cả tài khoản từ 04/12 đến 25/12/2026 (gồm Tuần 1–3): **2,20 USD**.

Tài liệu: [báo cáo Word](docs/Bao%20cao%20tuan%203%20-%20SSM%20Fleet.docx) · [worklog, số giờ, sự cố](docs/worklogs/week-03.md) · [minh chứng](evidence/week3/) · [khai báo AI](docs/worklogs/week-03-ai-declaration.md)

### Cấu hình chuẩn được áp dụng

| Hệ điều hành        | File do Document quản lý                                               | Nguồn giá trị                                           |
| ------------------- | ---------------------------------------------------------------------- | ------------------------------------------------------- |
| Amazon Linux 2023   | `/etc/motd.d/90-fleetlab`, `/etc/fleetlab/app.conf`                    | `/fleetlab/dev/app/motd`, `/fleetlab/dev/app/log-level` |
| Windows Server 2022 | `C:\ProgramData\fleetlab\motd.txt`, `C:\ProgramData\fleetlab\app.conf` | như trên                                                |

Patch baseline (phê duyệt sau 7 ngày): Amazon Linux lấy bản Security/Bugfix mức Critical, Important, Medium; Windows lấy CriticalUpdates/SecurityUpdates mức Critical, Important.

## 7. Làm việc với Git

```bash
git init -b main
git add .gitignore README.md config.env.example iac docs scripts evidence
git commit -m "docs: nghiên cứu dịch vụ và thiết kế kiến trúc tuần 1"
git remote add origin https://github.com/huyqt0602/cloud-ssm-fleet-management.git
git push -u origin main
```

Từ Tuần 2, **mỗi phần việc commit riêng** với tiền tố `[W2-0X-src|edit|evidence]` (Tuần 3: `[W3-0X-...]`) để báo cáo nêu link commit. Nên **commit nhỏ, đều, theo từng việc** (nghiên cứu → thiết kế → IaC → scripts → minh chứng → worklog) và push trong tuần làm việc; `config.env` đã nằm trong `.gitignore` nên không bị đẩy lên.

## 8. Tuân thủ ràng buộc đề tài

Region `us-east-1`/`us-west-2` · chỉ `LabRole`/`LabInstanceProfile` (không tạo IAM) · EC2 nano→large, ≤ 9 instance, ≤ 32 vCPU · EBS ≤ 100 GB gp2/gp3 · tag Project/Owner · stop/xóa sau mỗi buổi · báo cáo chi phí cuối đợt · bằng chứng có Account ID, Region, thời gian. Bảng đối chiếu: [aws-services-study.md §9](docs/research/aws-services-study.md).

## 9. Khai báo sử dụng AI

Có dùng LLM/AI hỗ trợ (tham khảo, sinh nháp tài liệu/code/script). Mọi tài nguyên được tự triển khai và chạy trên Learner Lab; xem [Tuần 1](docs/worklogs/week-01-ai-declaration.md), [Tuần 2](docs/worklogs/week-02-ai-declaration.md) và [Tuần 3](docs/worklogs/week-03-ai-declaration.md).
