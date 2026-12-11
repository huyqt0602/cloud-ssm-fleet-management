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
