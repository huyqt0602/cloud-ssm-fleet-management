# NGHIÊN CỨU CÁC DỊCH VỤ AWS – TUẦN 1

Đề tài: **Bulk Server Configuration Management with Systems Manager (Run Command, State Manager, Patch Manager)** – nhóm DevOps & IaC.
Sinh viên: Trương Quang Huy – MSSV 24110229.

Tài liệu này ghi lại kết quả nghiên cứu các dịch vụ dùng trong đề tài, cách chúng liên quan với nhau và những điểm cần lưu ý khi chạy trong AWS Learner Lab.

> Nguồn chính: tài liệu AWS Systems Manager User Guide, Amazon EC2 User Guide, Amazon S3 User Guide, Amazon CloudWatch Logs User Guide (xem mục Tài liệu tham khảo). Các số liệu giá/hạn mức cần đối chiếu lại trên trang chính thức vì AWS có thể thay đổi.

---

## 1. Bài toán và ý tưởng chung

Quản lý nhiều server bằng cách SSH/RDP từng máy không mở rộng được: tốn thời gian, dễ sai khác cấu hình (configuration drift), phải mở cổng 22/3389 (rủi ro bảo mật) và khó kiểm toán. **AWS Systems Manager (SSM)** giải quyết bằng một *control plane* duy nhất: một **SSM Agent** cài trên mỗi máy chủ chủ động kết nối ra dịch vụ SSM qua HTTPS, nhận lệnh/cấu hình và báo kết quả về. Nhờ đó:

- Không cần mở cổng vào (inbound) và không cần quản lý SSH key / mật khẩu RDP.
- Mỗi hành động đều có log (ai chạy, chạy gì, kết quả từng máy).
- Chọn máy mục tiêu theo **tag** thay vì liệt kê từng IP.

Ba năng lực trọng tâm của đề tài:

| Năng lực | Trả lời câu hỏi | Ví dụ trong đề tài |
| --- | --- | --- |
| **Run Command** | "Chạy lệnh X trên tất cả server NGAY BÂY GIỜ" | Chạy script kiểm tra phiên bản OS trên 4 máy cùng lúc |
| **State Manager** | "Đảm bảo server LUÔN ở cấu hình mong muốn" | Association tự ép banner/cấu hình mỗi N phút, báo compliance |
| **Patch Manager** | "Vá lỗi hệ điều hành đúng chuẩn và có báo cáo" | Baseline + Patch Group, Scan rồi Install, báo cáo compliance |

---

## 2. AWS Systems Manager

### 2.1 Managed node và SSM Agent
- **Managed node**: máy (EC2, on-prem) đã cài SSM Agent, có quyền gọi API SSM và kết nối được tới dịch vụ.
- SSM Agent được cài sẵn trên các AMI chính thức của Amazon Linux 2/2023 và Windows Server (2016 trở lên) do AWS cung cấp.
- Điều kiện để một EC2 trở thành managed node (trạng thái *Online* ở Fleet Manager):
  1. Có **IAM instance profile** cho phép gọi SSM (trong Learner Lab dùng sẵn `LabInstanceProfile`).
  2. Mạng ra được các endpoint `ssm`, `ssmmessages`, `ec2messages` qua HTTPS 443 (qua Internet Gateway/NAT hoặc VPC Interface Endpoint).
  3. Agent đang chạy.
- Kiểm tra: `aws ssm describe-instance-information` → `PingStatus = Online`.

### 2.2 Run Command
- Gửi một **Document** (ví dụ `AWS-RunShellScript` cho Linux, `AWS-RunPowerShellScript` cho Windows) tới nhiều máy cùng lúc.
- **Targets**: chọn theo `InstanceIds`, theo **tag** (`Key=tag:Project,Values=SSMFleet`) hoặc theo Resource Group.
- **Rate control**: `MaxConcurrency` (số máy chạy song song, hoặc %) và `MaxErrors` (dừng khi quá số lỗi) – quan trọng để triển khai an toàn kiểu "canary".
- **Output**: xem trên Console/CLI (bị cắt ở 48.000 ký tự), hoặc đẩy toàn bộ về **S3** và **CloudWatch Logs**.
- Mỗi lệnh có lịch sử, trạng thái từng máy (`Pending/InProgress/Success/Failed/TimedOut`).

### 2.3 State Manager
- Dùng **Association** để gắn một Document (kèm tham số) với một nhóm máy và **lịch chạy** (`rate(30 minutes)` hoặc cron).
- Mục tiêu là *duy trì trạng thái mong muốn*: nếu ai đó sửa tay làm lệch cấu hình, lần chạy kế tiếp sẽ ép về đúng.
- Có **compliance**: mỗi association báo `COMPLIANT` / `NON_COMPLIANT` cho từng máy.
- Document có sẵn thường dùng: `AWS-UpdateSSMAgent`, `AWS-GatherSoftwareInventory`, `AWS-RunPatchBaseline`.

### 2.4 Patch Manager
- **Patch baseline**: tập luật chọn bản vá được duyệt (loại: Security/Critical…, mức độ nghiêm trọng, số ngày chờ trước khi duyệt tự động, danh sách chặn/cho phép).
- AWS có **baseline định nghĩa sẵn** theo từng hệ điều hành, ví dụ `AWS-DefaultPatchBaseline` (Windows) và baseline mặc định cho Amazon Linux 2023. Có thể tạo **custom baseline** để kiểm soát chặt hơn (cần kiểm tra tên chính xác bằng `aws ssm describe-patch-baselines`).
- **Patch Group**: gắn tag **`Patch Group`** (có dấu cách, phân biệt hoa thường) lên EC2 để liên kết máy với baseline.
- Thực thi bằng Document **`AWS-RunPatchBaseline`** với tham số `Operation = Scan` (chỉ quét, không thay đổi máy) hoặc `Install` (cài và có thể reboot). Có thể chạy thủ công (Run Command), theo lịch (State Manager) hoặc trong **Maintenance Window**.
- Kết quả: **Patch compliance** theo từng máy (số bản vá `Installed`, `Missing`, `Failed`) và có thể xuất báo cáo (Patch Manager report) ra S3.
- Lưu ý: `Install` trên Windows thường kéo theo reboot → chọn `RebootOption` phù hợp và thực hiện ngoài giờ.

### 2.5 SSM Documents
- Document là tệp JSON/YAML mô tả hành động. Loại thường gặp: **Command** (cho Run Command/State Manager), **Automation** (runbook nhiều bước), **Session**.
- Đề tài yêu cầu **custom SSM Document**: ví dụ `Custom-ApplyBaselineConfig` nhận tham số (`motd`, `logLevel`) và có 2 bước (`aws:runShellScript` cho Linux và `aws:runPowerShellScript` cho Windows, phân nhánh bằng `precondition` theo `platformType`).
- Schema Command document: `schemaVersion: "2.2"`, mục `parameters`, `mainSteps`.

### 2.6 Parameter Store
- Kho cấu hình theo cây đường dẫn (`/fleetlab/dev/app/motd`).
- Loại: `String`, `StringList`, `SecureString` (mã hóa KMS). Tầng **Standard** miễn phí (giá trị ≤ 4 KB, tối đa 10.000 tham số/region/tài khoản); tầng **Advanced** tính phí.
- Có thể lấy giá trị trong Document/script (`aws ssm get-parameter`) hoặc tham chiếu động `{{ssm:/path}}` trong tham số của Document.
- **Quy tắc đặt tên**: tên tham số không được bắt đầu bằng `aws` hoặc `ssm` (không phân biệt hoa thường) → vì vậy đề tài dùng tiền tố `/fleetlab/…` thay vì `/ssmfleet/…` (đã gặp và sửa trong quá trình viết template – xem mục sự cố trong worklog).

### 2.7 Các tính năng hỗ trợ
- **Fleet Manager / Inventory**: xem danh sách managed node, thu thập phần mềm/cấu hình.
- **Session Manager**: mở shell qua trình duyệt không cần SSH (có thể dùng để đối chứng trong demo).
- **Compliance**: tổng hợp trạng thái tuân thủ của Patch và Association.

---

## 3. Amazon EC2

- Đề tài dùng **tối đa 4 instance nhỏ**: 2 Amazon Linux 2023 + 2 Windows Server.
- Gợi ý cỡ máy: Linux `t3.micro`; Windows `t3.medium` (Windows cần ≥ 2 GB RAM để chạy mượt). Tất cả nằm trong giới hạn "nano → large", 2 vCPU/máy ⇒ tổng 8 vCPU (≤ 32 vCPU, ≤ 9 instance).
- **Instance profile**: bắt buộc dùng `LabInstanceProfile` (chứa `LabRole`). Không tạo IAM role/user.
- **IMDSv2**: nên bắt buộc (`HttpTokens=required`) – thực hành bảo mật tốt, đã áp dụng ở script smoke test.
- **EBS**: tổng ≤ 100 GB, loại gp2/gp3 → dùng gp3 8–30 GB/máy.
- **Chi phí** tính theo giờ khi *running* → phải **stop/terminate sau mỗi buổi làm việc**. Instance dừng (stopped) không tính giờ chạy nhưng vẫn tính tiền EBS.
- AMI mới nhất lấy qua SSM Parameter public, ví dụ `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64` (không hard-code AMI ID).

---

## 4. Amazon VPC (mạng)

| Thành phần | Quyết định | Lý do |
| --- | --- | --- |
| VPC | `10.20.0.0/16` riêng cho đề tài | Tách biệt khỏi default VPC, dễ gắn tag/dọn dẹp |
| Subnet | 2 public subnet ở 2 AZ | Thể hiện phân tán fleet, vẫn rất rẻ |
| Đường ra Internet | Internet Gateway + public IP | **Tránh NAT Gateway** (≈ $0.045/giờ + dữ liệu) và Interface Endpoint (tính phí theo giờ/AZ) |
| Security Group | **0 inbound**; outbound 443 và 80 | Không SSH/RDP; SSM Agent chỉ cần kết nối ra |
| S3 Gateway Endpoint | Có (miễn phí) | Lưu lượng tới S3 đi qua mạng AWS |

Lưu ý: Security Group **không** lọc lưu lượng tới DNS của Amazon, metadata (169.254.169.254), Amazon Time Sync và dịch vụ kích hoạt license Windows → không cần mở thêm rule cho các dịch vụ này.

Phương án production thay thế (ghi nhận, không dùng vì chi phí): subnet private + 3 Interface Endpoint (`ssm`, `ssmmessages`, `ec2messages`) hoặc NAT Gateway.

---

## 5. IAM trong Learner Lab

- Không có quyền tạo IAM user/role/policy. Mọi dịch vụ phải dùng **`LabRole`**; EC2 dùng **`LabInstanceProfile`**.
- Hệ quả thiết kế: template CloudFormation **không có tài nguyên `AWS::IAM::*`**; chỉ tham chiếu ARN `arn:aws:iam::<AccountId>:role/LabRole` ở phần Outputs.
- Các tính năng cần tạo role riêng (ví dụ *Quick Setup*, *Default Host Management Configuration*) có thể không dùng được → chọn cách gắn instance profile trực tiếp.

---

## 6. Amazon S3

Vai trò trong đề tài: nơi lưu **output Run Command**, **báo cáo patch/compliance**, **SSM Document/script**, **inventory**.

Thiết kế bucket `fleetlab-<MSSV>-<AccountId>` (tên bucket duy nhất toàn cầu nên gắn AccountId):
- Mã hóa mặc định SSE-S3 (AES-256).
- Bật đủ 4 cờ **Block Public Access**.
- Bucket policy từ chối truy cập không dùng TLS (`aws:SecureTransport = false`).
- Lifecycle: xóa `run-command-output/` sau 30 ngày, hủy multipart upload dở sau 1 ngày (tiết kiệm).
- Không bật versioning để việc dọn dẹp cuối đợt đơn giản (`aws s3 rm --recursive` là đủ).
- Prefix: `run-command-output/`, `patch-reports/`, `ssm-documents/`, `scripts/`, `inventory/`.

---

## 7. Amazon CloudWatch

- **Logs**: 2 log group `/fleetlab/run-command` và `/fleetlab/patch-manager`, retention 7 ngày (tránh phí lưu trữ vô hạn).
- Tuần 3 sẽ thêm **metric/alarm** (ví dụ số lệnh Run Command thất bại, compliance `NON_COMPLIANT`) và dashboard.
- Run Command ghi output sang CloudWatch bằng tùy chọn `--cloud-watch-output-config`.

---

## 8. Infrastructure as Code (CloudFormation)

- Toàn bộ hạ tầng nền tảng viết trong `iac/foundation.yaml` (CloudFormation) để **lặp lại được** và **xóa sạch bằng một lệnh**.
- Dùng `Parameters` (MSSV, tag, CIDR), `Conditions` (bật/tắt S3 Endpoint), `Outputs` (ID tài nguyên cho tuần sau).
- Tag được gắn cả trong từng tài nguyên lẫn ở mức stack (`--tags`) → bảo đảm không sót.
- Kiểm tra tĩnh bằng `cfn-lint`; kiểm tra sau triển khai bằng `scripts/03_verify_foundation.sh`.
- Các hướng thay thế đã cân nhắc: Terraform (cần cài thêm, không có sẵn trong CloudShell), AWS CDK (quá nặng cho tuần nền tảng).

---

## 9. Ràng buộc đề tài ↔ cách đáp ứng

| Ràng buộc | Cách đáp ứng |
| --- | --- |
| Chỉ dùng region `us-east-1` / `us-west-2` | Script chặn region khác; mặc định `us-east-1` |
| Dùng LabRole / LabInstanceProfile, không tạo IAM | Template không có tài nguyên IAM |
| EC2 nano → large, ≤ 9 instance, ≤ 32 vCPU | Kế hoạch 4 instance, 8 vCPU |
| ≤ 4 EC2 nhỏ, stop sau mỗi buổi | Script `01` cảnh báo nếu > 4; `05` dọn dẹp |
| EBS ≤ 100 GB (gp2/gp3) | gp3, 8–30 GB/máy |
| Tag Project/Owner trên mọi tài nguyên | Template + stack tags + script verify |
| Dừng/xóa tài nguyên sau mỗi buổi, báo chi phí | `05_cleanup_foundation.sh`, bảng chi phí trong báo cáo |
| Bằng chứng có Account ID, Region, thời gian | `evidence_banner` trong mọi script + hướng dẫn chụp ảnh |
| Khai báo phần AI hỗ trợ | Mục khai báo trong worklog và form nộp |

---

## 10. Rủi ro và cách giảm thiểu

| Rủi ro | Mức | Giảm thiểu |
| --- | --- | --- |
| Quên tắt EC2 → hết ngân sách Lab | Cao | Chạy `05_cleanup` cuối mỗi buổi; kiểm tra Billing |
| Instance không lên *Online* trên SSM | Trung bình | Kiểm tra instance profile, route IGW, SG egress 443, public IP; dùng smoke test |
| Learner Lab chặn một API (VPC endpoint, Tagging API…) | Thấp–TB | Tham số `EnableS3GatewayEndpoint=false`; script chỉ cảnh báo khi không đọc được IAM |
| Phiên Lab hết hạn giữa chừng | Trung bình | Mọi thứ nằm trong IaC → dựng lại bằng 1 lệnh |
| Patch Install làm máy reboot ngoài ý muốn | Trung bình | Dùng `Scan` trước, `Install` có kiểm soát (tuần 2–3) |

---

## Tài liệu tham khảo

1. AWS, *AWS Systems Manager User Guide* – Run Command, State Manager, Patch Manager, Documents, Parameter Store. https://docs.aws.amazon.com/systems-manager/
2. AWS, *Setting up Systems Manager for EC2 instances* (instance profile, endpoint requirements). https://docs.aws.amazon.com/systems-manager/latest/userguide/systems-manager-setting-up-ec2.html
3. AWS, *Amazon EC2 User Guide*. https://docs.aws.amazon.com/ec2/
4. AWS, *Amazon VPC User Guide – Security group rules (traffic not filtered)*. https://docs.aws.amazon.com/vpc/
5. AWS, *Amazon S3 User Guide – Security best practices*. https://docs.aws.amazon.com/s3/
6. AWS, *Amazon CloudWatch Logs User Guide*. https://docs.aws.amazon.com/cloudwatch/
7. AWS, *AWS CloudFormation User Guide*. https://docs.aws.amazon.com/cloudformation/
8. Huỳnh Xuân Phụng, Đề cương môn học Điện toán đám mây, ĐH Công nghệ Kỹ thuật TP.HCM.


## 11. Bổ sung Tuần 2: Session Manager, Fleet Manager, instance profile

- **Instance profile / IAM role:** EC2 không gắn role trực tiếp mà qua *instance profile*. SSM Agent lấy credentials tạm của role qua metadata (IMDSv2). Role cần quyền `ssm`, `ssmmessages`, `ec2messages` (tương đương `AmazonSSMManagedInstanceCore`). Learner Lab không cho tạo IAM nên dùng `LabInstanceProfile` có sẵn.
- **Session Manager:** mở shell (bash/PowerShell) qua kênh WebSocket `ssmmessages`; không cần cổng 22/3389, key pair hay mật khẩu; có lịch sử phiên (`describe-sessions`), tùy chọn ghi log ra S3/CloudWatch (Tuần 3). CLI cần `session-manager-plugin`; `get-connection-status` cho biết node có thể mở phiên.
- **Fleet Manager:** giao diện Console quan sát managed node (OS, phiên bản SSM Agent, IP, lần ping, tag) và công cụ trên node (file system, processes, services, event logs; Windows có thêm registry và remote desktop). Dữ liệu cùng nguồn với `describe-instance-information`.
- **Run Command theo tag:** `Targets=tag:OS=Linux|Windows`, `MaxConcurrency`, `MaxErrors`; output ghi S3 và CloudWatch.
- **AMI qua SSM Parameter công khai:** `/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64`, `/aws/service/ami-windows-latest/Windows_Server-2022-English-Full-Base`.
