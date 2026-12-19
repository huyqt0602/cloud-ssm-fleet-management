# ÔN VẤN ĐÁP – TUẦN 1

Đề tài yêu cầu sinh viên **giải thích được mọi cấu hình/đoạn code**. Hãy tự trả lời các câu dưới đây bằng lời của mình *trước khi* xem đáp án gợi ý, và mở file tương ứng để đối chiếu.

| # | Câu hỏi | Gợi ý trả lời | Xem ở |
| :-: | --- | --- | --- |
| 1 | Làm sao quản lý server mà không mở SSH/RDP? | SSM Agent chủ động kết nối **ra** SSM qua HTTPS 443 và nhận lệnh; nên SG không cần inbound | `architecture-design.md` §3 |
| 2 | Điều kiện để một EC2 thành managed node? | Có SSM Agent, có instance profile cho SSM (`LabInstanceProfile`), ra được `ssm`/`ssmmessages`/`ec2messages` qua 443 | `aws-services-study.md` §2.1 |
| 3 | Vì sao không dùng NAT Gateway? | Tính phí theo giờ + dữ liệu; public subnet + IGW + SG 0 inbound vẫn an toàn và rẻ hơn | `architecture-design.md` §5 |
| 4 | Security Group có chặn được DNS/metadata không? | Không – các dịch vụ link-local/DNS/time sync/license Windows không bị SG lọc | `aws-services-study.md` §4 |
| 5 | Run Command, State Manager, Patch Manager khác nhau thế nào? | Chạy ngay · duy trì trạng thái theo lịch · vá OS có baseline + compliance | `aws-services-study.md` §1 |
| 6 | `MaxConcurrency` và `MaxErrors` để làm gì? | Giới hạn số máy chạy song song và dừng khi lỗi quá ngưỡng – triển khai an toàn kiểu canary | §2.2 |
| 7 | Patch Group là gì? | Tag `Patch Group` trên EC2 để liên kết máy với một patch baseline | §2.4 |
| 8 | Vì sao tên Parameter không bắt đầu bằng `ssm`? | AWS bảo lưu tiền tố `aws`/`ssm` cho tham số hệ thống; vì vậy dùng `/fleetlab/...` | §2.6 |
| 9 | Template có tạo IAM không? Vì sao? | Không. Learner Lab cấm tạo IAM; dùng `LabRole`/`LabInstanceProfile` có sẵn, chỉ xuất ARN ở Outputs | `foundation.yaml` Outputs |
| 10 | Tag được gắn bằng những cách nào? Làm sao kiểm chứng? | Trong template, `--tags` mức stack, `--tagging` cho object S3, `--tag-specifications` cho EC2; kiểm chứng bằng `03_verify_foundation.sh` và Tagging API | `tagging-standards.md` §2 |
| 11 | Bucket S3 bảo mật thế nào? | SSE-S3, Block Public Access 4 cờ, policy từ chối không TLS, lifecycle xóa output sau 30 ngày | `foundation.yaml` |
| 12 | Vì sao bucket có AccountId trong tên? | Tên bucket phải duy nhất toàn cầu | `foundation.yaml` |
| 13 | S3 Gateway Endpoint có tốn tiền không? Dùng để làm gì? | Miễn phí; đưa lưu lượng S3 đi qua mạng AWS | §4 |
| 14 | IMDSv2 là gì, vì sao bắt buộc? | Metadata cần token (session) – chống SSRF đánh cắp credentials; `HttpTokens=required` | `04_smoke_test_ssm.sh` |
| 15 | Chi phí fleet tính thế nào, kiểm soát ra sao? | Theo giờ running + EBS; chạy khi làm việc, terminate cuối buổi, kiểm tra Billing | `architecture-design.md` §7 |
| 16 | Phần nào do AI hỗ trợ? Bạn sửa gì? | Trả lời theo `week-01-ai-declaration.md` – chỉ nói điều đúng sự thật | |

## Việc nên tự làm để "làm chủ" sản phẩm (và để khai báo AI trung thực)

1. Đọc từng dòng `iac/foundation.yaml`; thử đổi CIDR/prefix và triển khai lại.
2. Cố tình chạy `03_verify_foundation.sh` khi thiếu một tag để thấy FAIL, rồi sửa lại.
3. Trong smoke test, xem trên Console: *Fleet Manager → node Online*, *Run Command → Command history*, file output trên S3.
4. Tự vẽ lại sơ đồ bằng công cụ bạn quen (draw.io…) cho khớp tài nguyên bạn thực sự tạo.


---

# ÔN VẤN ĐÁP – TUẦN 2

| # | Câu hỏi | Gợi ý trả lời | Xem ở |
| :-: | --- | --- | --- |
| 17 | Learner Lab không tạo được IAM, vậy "cấu hình IAM Role/Instance Profile" ở Tuần 2 là gì? | Gắn `LabInstanceProfile` (chứa `LabRole`) vào EC2 qua `IamInstanceProfile` và kiểm tra bằng `07_verify_iam_ssm.sh` | `iac/fleet.yaml`, `07_verify_iam_ssm.sh` |
| 18 | Instance profile khác IAM role thế nào? | Role là tập quyền; instance profile là "vỏ bọc" để gắn role vào EC2; agent lấy credentials tạm qua metadata | `iam-ssm-connectivity.png` |
| 19 | Quyền tối thiểu để EC2 thành managed node? | `ssm:*` (UpdateInstanceInformation…), `ssmmessages:*`, `ec2messages:*` ≈ `AmazonSSMManagedInstanceCore` | `architecture-design.md` §3.1 |
| 20 | Session Manager khác SSH ở điểm nào? Vì sao không cần mở cổng? | Kênh WebSocket qua `ssmmessages` do agent kết nối ra; có lịch sử phiên; không key/mật khẩu | `08_check_session_manager.sh` |
| 21 | Fleet Manager lấy dữ liệu ở đâu? Khi nào node không hiện? | Từ danh sách managed node của Systems Manager; thiếu agent/profile/đường ra 443 thì không hiện | `09_check_fleet_manager.sh` |
| 22 | Vì sao chọn máy theo `tag:OS` mà không theo Instance ID? | Thêm/bớt máy không sửa lệnh; document Linux/Windows khác nhau | `10_run_command_by_tag.sh` |
| 23 | `MaxConcurrency=1`, `MaxErrors=1` nghĩa là gì? | Mỗi lần 1 máy; dừng khi quá 1 máy lỗi | `10_run_command_by_tag.sh` |
| 24 | Vì sao Windows dùng `t3.medium`, Linux `t3.micro`? | Windows cần ~4 GB RAM; Linux nhẹ; tổng 8 vCPU ≤ 32 | `fleet.yaml` |
| 25 | Vì sao tách `fleet.yaml` khỏi `foundation.yaml`? | Dừng/xóa EC2 độc lập với VPC/S3; kiểm soát chi phí | `architecture-design.md` §5 |
| 26 | Cuối buổi phải làm gì, vì sao? | `11_fleet_power.sh stop`: EC2 tính phí theo giờ, Windows có phí license | `11_fleet_power.sh` |
| 27 | Phần nào AI tạo, phần nào em sửa? Số giờ thật? | Trả lời theo `week-02-ai-declaration.md`, `week-02-hours.csv` và các commit `-src`/`-edit` | |
