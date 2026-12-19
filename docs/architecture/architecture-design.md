# THIẾT KẾ KIẾN TRÚC HỆ THỐNG

> **Phiên bản 2 (Tuần 2):** hoàn thiện sơ đồ với fleet 4 EC2, kết nối IAM ↔ SSM, Session Manager và Fleet Manager. Phiên bản 1 (Tuần 1) vẫn xem được trong lịch sử Git.

Đề tài: **Bulk Server Configuration Management with Systems Manager (Run Command, State Manager, Patch Manager)** – nhóm DevOps & IaC
Sinh viên: Trương Quang Huy – MSSV 24110229 · GVHD: Huỳnh Xuân Phụng
Môi trường: AWS Academy Learner Lab · Region `us-east-1`

## 1. Mục tiêu thiết kế

1. Quản lý một **fleet 4 EC2** (2 Amazon Linux 2023 + 2 Windows Server) **không dùng SSH/RDP**.
2. Chạy lệnh hàng loạt (Run Command), duy trì cấu hình mong muốn (State Manager) và vá hệ điều hành có báo cáo (Patch Manager).
3. Cấu hình tập trung bằng Parameter Store; output/báo cáo lưu ở S3 và CloudWatch.
4. 100 % hạ tầng là mã (CloudFormation + script), tuân thủ ràng buộc Learner Lab, **chi phí thấp nhất có thể**.

## 2. Sơ đồ kiến trúc tổng thể

![Kiến trúc tổng thể](diagrams/architecture.png)

*Hình 1. Kiến trúc tổng thể (v2). Xanh lá = dựng ở Tuần 1; xanh ngọc = hoàn thành ở Tuần 2 (4 EC2, Session Manager, Fleet Manager, Run Command); vàng nét đứt = kế hoạch Tuần 3–4. File nguồn: [`diagrams/architecture.svg`](diagrams/architecture.svg).*

## 3. Luồng quản lý máy chủ

![Luồng Run Command](diagrams/workflow.png)

*Hình 2. Luồng Run Command / State Manager / Patch Manager. Nguồn Mermaid: [`diagrams/workflow.mmd`](diagrams/workflow.mmd).*

Điểm mấu chốt: **mọi kết nối do SSM Agent khởi tạo từ trong ra ngoài qua HTTPS 443**. Vì thế Security Group không cần bất kỳ rule inbound nào và không có cổng 22/3389 để bị tấn công.

### 3.1. Kết nối IAM Role / Instance Profile ↔ Systems Manager

![IAM - SSM - Session Manager - Fleet Manager](diagrams/iam-ssm-connectivity.png)

*Hình 3. Chuỗi kết nối từ EC2 đến Systems Manager, Session Manager và Fleet Manager. Nguồn: [`diagrams/iam-ssm-connectivity.svg`](diagrams/iam-ssm-connectivity.svg).*

1. EC2 được gắn **instance profile** `LabInstanceProfile` (chứa `LabRole`) ngay khi khởi chạy (`IamInstanceProfile` trong `iac/fleet.yaml`).
2. SSM Agent lấy **credentials tạm thời** của role qua IMDSv2 (`HttpTokens=required`).
3. Agent gọi HTTPS 443 tới `ssm`, `ssmmessages`, `ec2messages` (đi ra qua Internet Gateway) và đăng ký thành *managed node* (`PingStatus=Online`).
4. **Fleet Manager** hiển thị các managed node (dữ liệu từ `DescribeInstanceInformation`). **Session Manager** mở kênh WebSocket qua `ssmmessages` – vẫn do agent chủ động kết nối ra, nên không cần cổng 22/3389.
5. Trong Learner Lab **không tạo được IAM role**, nên Tuần 2 chỉ *cấu hình bằng cách gắn* instance profile có sẵn và *kiểm tra* (script `07_verify_iam_ssm.sh`): profile → role, trust policy `ec2.amazonaws.com`, các quyền `ssm`/`ssmmessages`/`ec2messages`.

## 4. Bảng thành phần

| # | Thành phần | Cấu hình | Triển khai | Vai trò |
| --- | --- | --- | --- | --- |
| 1 | VPC `fleetlab-vpc` | `10.20.0.0/16`, DNS support + hostnames | Tuần 1 | Mạng riêng của đề tài |
| 2 | 2 public subnet | `10.20.1.0/24` (AZ-a), `10.20.2.0/24` (AZ-b), auto-assign public IP | Tuần 1 | Chứa fleet ở 2 AZ |
| 3 | Internet Gateway + route table | `0.0.0.0/0 → IGW` | Tuần 1 | Đường ra Internet cho SSM Agent |
| 4 | S3 Gateway Endpoint | gắn vào route table | Tuần 1 | Đường S3 nội bộ, miễn phí |
| 5 | Security Group `fleetlab-fleet-sg` | 0 inbound; outbound TCP 443, 80 | Tuần 1 | Bảo vệ fleet |
| 6 | S3 bucket | SSE-S3, Block Public Access, chỉ TLS, lifecycle 30 ngày | Tuần 1 | Output, báo cáo, document, script |
| 7 | CloudWatch Log Groups | `/fleetlab/run-command`, `/fleetlab/patch-manager`, 7 ngày | Tuần 1 | Log tập trung |
| 8 | Parameter Store | `/fleetlab/dev/*` (4 tham số) | Tuần 1 | Cấu hình mong muốn |
| 9 | IAM (có sẵn) | `LabRole`, `LabInstanceProfile` | Có sẵn | Quyền cho EC2/SSM |
| 10 | 4 EC2 managed node (`iac/fleet.yaml`) | 2× AL2023 `t3.micro`, 2× Windows Server 2022 `t3.medium`, gp3, IMDSv2, `LabInstanceProfile`; tag `OS`, `Role`, `Patch Group` | **Tuần 2 – đã làm** | Fleet được quản lý |
| 11 | Session Manager + Fleet Manager | `start-session`, danh sách managed node | **Tuần 2 – đã làm** | Truy cập shell không SSH/RDP; quan sát fleet |
| 11b | Run Command theo tag | `Targets=tag:OS`, `MaxConcurrency`, `MaxErrors`, output → S3 + CloudWatch | **Tuần 2 – đã làm** | Chạy lệnh hàng loạt |
| 11c | SSM Document tùy chỉnh | Command doc schema 2.2 | Tuần 3 | Áp cấu hình chuẩn |
| 12 | State Manager association | Theo lịch, nhắm `tag:Project` | Tuần 3 | Ép cấu hình, báo compliance |
| 13 | Patch baseline + Patch Group | Scan/Install | Tuần 3 | Vá OS, báo cáo |
| 14 | CloudWatch alarm / dashboard | | Tuần 3 | Giám sát |

## 5. Các quyết định thiết kế (và lý do)

| Quyết định | Phương án khác | Lý do chọn |
| --- | --- | --- |
| Public subnet + IGW, **không NAT** | NAT Gateway; Interface Endpoint ×3 | NAT/Endpoint tính tiền theo giờ, tốn ngân sách Lab; public subnet + SG 0 inbound vẫn an toàn vì không có đường vào |
| **0 inbound** | Mở 22/3389 từ IP cá nhân | Đúng yêu cầu "không SSH"; giảm bề mặt tấn công |
| Chọn máy bằng **tag** `Project` | Liệt kê Instance ID | Thêm/bớt máy không phải sửa lệnh; đúng tinh thần quản lý hàng loạt |
| 2 subnet / 2 AZ | 1 subnet | Thể hiện phân tán, phí không đổi |
| IaC CloudFormation | Click Console | Lặp lại được, xóa sạch bằng 1 lệnh, làm bằng chứng IaC |
| Không bật versioning S3 | Bật versioning | Dọn dẹp cuối đợt đơn giản; dữ liệu chỉ là output tạm |
| Parameter Store Standard | Advanced / Secrets Manager | Miễn phí; chưa có bí mật cần mã hóa ở giai đoạn này |
| Windows `t3.medium` | `t3.small` | Windows cần ~4 GB RAM để phản hồi tốt khi patch; vẫn trong giới hạn "nano → large" |

### Quyết định bổ sung ở Tuần 2

| Quyết định | Phương án khác | Lý do chọn |
| --- | --- | --- |
| Fleet ở stack riêng `iac/fleet.yaml` (tham số lấy từ Outputs của foundation) | Nhét EC2 vào `foundation.yaml` | Xóa/dựng lại EC2 mà không đụng VPC/S3; dừng chi phí độc lập |
| Chỉ **gắn** `LabInstanceProfile`, không tạo role | Tạo role + instance profile riêng | Learner Lab cấm IAM; role có sẵn đã đủ quyền SSM |
| Tag `OS=Linux/Windows` để chọn máy cho Run Command | Liệt kê Instance ID | Document `AWS-RunShellScript` / `AWS-RunPowerShellScript` chỉ chạy đúng nền tảng |
| Dừng (stop) fleet cuối buổi bằng `11_fleet_power.sh` | Terminate rồi dựng lại | Giữ nguyên instance cho tuần sau; chỉ trả phí EBS khi dừng |

## 6. Bảo mật

- Không có inbound; không SSH key; không RDP password.
- IMDSv2 bắt buộc trên mọi EC2 (script đã đặt `HttpTokens=required`).
- S3: SSE-S3, chặn public, từ chối HTTP thường (`aws:SecureTransport`).
- Tất cả truy cập qua `LabRole`; không có credentials trong repo (`config.env` nằm trong `.gitignore`).
- Session Manager thay SSH/RDP: không SSH key, không mật khẩu RDP; mọi phiên có lịch sử (`describe-sessions`) và truy vết bằng CloudTrail.
- Mọi hành động Run Command đều có lịch sử + output lưu S3/CloudWatch → kiểm toán được.

## 7. Ước tính chi phí (cần đối chiếu lại trên AWS Pricing Calculator)

| Hạng mục | Cách tính | Ước tính |
| --- | --- | --- |
| VPC, subnet, IGW, SG, S3 Gateway Endpoint | Miễn phí | $0 |
| Systems Manager (Run Command, State Manager, Patch Manager, Parameter Standard) trên EC2 | Không phụ phí cho managed node EC2 | $0 |
| S3 + CloudWatch Logs (dung lượng nhỏ, retention 7 ngày) | Theo GB/lượt | gần $0 |
| EC2 Linux `t3.micro` × 2 | ≈ $0.0104/giờ/máy (Linux, on-demand `us-east-1`) | ≈ $0.02/giờ |
| EC2 Windows `t3.medium` × 2 | giá Linux + phí license Windows, cỡ vài chục cent/giờ cho cả 2 máy | tham khảo ≈ $0.12–0.18/giờ |
| EBS gp3 4 × ~30 GB | theo GB-tháng, nhỏ | vài chục cent/tháng |

**Quy tắc kiểm soát**: fleet chỉ chạy khi làm việc (ước tính ≤ 30–40 giờ cả đợt) → tổng ước tính vài đô-la, thấp hơn nhiều so với ngân sách Lab. Con số thực tế sẽ được lấy từ Billing ở báo cáo cuối đợt.

## 8. Giới hạn đã biết

- Learner Lab có thể chặn một số API; template có tham số `EnableS3GatewayEndpoint` làm phương án dự phòng.
- Phiên Lab tự dừng sau thời gian nhất định; hạ tầng nền tảng (VPC/S3/Parameter) vẫn tồn tại nhưng EC2 có thể cần khởi động lại → mọi thứ viết thành script để dựng lại nhanh.
