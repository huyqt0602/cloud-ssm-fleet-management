# QUY CHUẨN GẮN TAG VÀ ĐẶT TÊN TÀI NGUYÊN AWS

Đề tài: **Bulk Server Configuration Management with Systems Manager** · Sinh viên: Trương Quang Huy (24110229)

## 1. Tag bắt buộc

Mọi tài nguyên tạo ra (VPC, subnet, IGW, route table, Security Group, EC2, EBS volume, S3 bucket/object, Log Group, SSM Parameter…) phải có **tối thiểu** các tag:

| Tag key | Giá trị | Ý nghĩa |
| --- | --- | --- |
| `Project` | `SSMFleet` | Tên đề tài – dùng để lọc, tính chi phí, và để SSM chọn máy mục tiêu |
| `Owner` | `24110229` | MSSV của sinh viên (làm một mình) |
| `Environment` | `Development` | Môi trường |

Đề tài yêu cầu bắt buộc `Project` và `Owner`; `Environment` được thêm theo thông lệ của môn học.

Tag bổ sung cho EC2 (Tuần 2, gắn trong `iac/fleet.yaml`):

| Tag key | Giá trị | Dùng để |
| --- | --- | --- |
| `Role` | `fleet-node` | script lọc đúng 4 máy của fleet (loại smoke test) |
| `OS` | `Linux` / `Windows` | Run Command chọn máy theo tag (`Targets=tag:OS`) |
| `Patch Group` | `fleetlab-dev` | liên kết với patch baseline ở Tuần 3 (key có **dấu cách**, đúng chữ hoa/thường) |

## 2. Cách gắn tag trong repo

| Cách | Vị trí | Ghi chú |
| --- | --- | --- |
| Trong template | `iac/foundation.yaml` – block `Tags` của từng tài nguyên | Tham số `ProjectTag`, `OwnerTag`, `EnvironmentTag` |
| Mức stack | `--tags` trong `scripts/02_deploy_foundation.sh` | CloudFormation lan truyền tag xuống tài nguyên hỗ trợ |
| Object S3 | `--tagging` khi tạo prefix | Cùng 3 tag |
| EC2 + EBS lúc chạy | `--tag-specifications` ở `scripts/04_smoke_test_ssm.sh` và Tuần 2 | Phải tag cả `instance` và `volume` |
| Kiểm tra | `scripts/03_verify_foundation.sh` | Đọc lại tag thực tế và so với giá trị mong đợi |

Kiểm tra nhanh bằng CLI:

```bash
aws resourcegroupstaggingapi get-resources \
  --tag-filters Key=Project,Values=SSMFleet \
  --query 'ResourceTagMappingList[].ResourceARN' --output text | tr '\t' '\n'
```

## 3. Quy ước đặt tên

| Loại | Mẫu | Ví dụ |
| --- | --- | --- |
| Tiền tố chung (`NamePrefix`) | `fleetlab` | |
| VPC / IGW / Route table | `<prefix>-vpc`, `-igw`, `-public-rt` | `fleetlab-vpc` |
| Subnet | `<prefix>-public-a`, `-public-b` | `fleetlab-public-a` |
| Security Group | `<prefix>-fleet-sg` | `fleetlab-fleet-sg` |
| S3 bucket | `<prefix>-<MSSV>-<AccountId>` | `fleetlab-24110229-123456789012` |
| CloudWatch Log Group | `/<prefix>/<chức-năng>` | `/fleetlab/run-command` |
| SSM Parameter | `/<prefix>/dev/<nhóm>/<tên>` | `/fleetlab/dev/app/motd` |
| EC2 (Tuần 2) | `<prefix>-<os>-<số>` | `fleetlab-linux-1`, `fleetlab-win-1` |
| CloudFormation stack | `ssmfleet-foundation` | |

> Lưu ý: tên Parameter Store **không được bắt đầu bằng `aws` hoặc `ssm`**, vì vậy `NamePrefix` là `fleetlab` chứ không phải `ssmfleet`.

## 4. Quy tắc IAM

- Không tạo IAM user/role/policy (Learner Lab không cho phép).
- Chỉ dùng `LabRole` (`arn:aws:iam::<AccountId>:role/LabRole`) và `LabInstanceProfile` cho EC2.

## 5. Quy tắc vận hành mỗi buổi làm việc

1. Mở Learner Lab → chạy `./scripts/01_check_prereqs.sh` (kiểm tra số instance, region, danh tính).
2. Làm việc.
3. Cuối buổi: **stop hoặc terminate** mọi EC2; kiểm tra Billing; chụp ảnh có Account ID + Region + giờ.
4. Cuối đợt: `./scripts/05_cleanup_foundation.sh` và chụp ảnh xác nhận đã dọn sạch.
