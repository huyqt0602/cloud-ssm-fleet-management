# KHAI BÁO SỬ DỤNG AI – TUẦN 1

Nội dung dùng để điền vào phần "Khai báo từng công cụ AI đã dùng" của form nộp báo cáo.
Đề tài cho phép dùng AI để tham khảo, sinh code và gỡ lỗi, **nhưng phải nêu rõ phần nào do AI hỗ trợ** và sinh viên phải giải thích được mọi cấu hình/đoạn code khi vấn đáp.

> **Quan trọng – trung thực:** Ô "Phần bạn đã sửa / hoàn thiện" bên dưới chỉ được viết **những gì bạn thực sự đã làm**. GVHD sẽ đối chiếu với lịch sử commit và vấn đáp. Hãy điền sau khi bạn đã chạy và chỉnh sửa thật; các gạch đầu dòng ở dưới là *gợi ý* việc bạn nên làm để thật sự làm chủ sản phẩm.

---

## Công cụ AI #1

**Công cụ AI:** Claude (Anthropic)

**Phiên bản / model:** Claude Sonnet 5.5 (`claude-sonnet-5-5`)

**Prompt đã dùng:**

```
Đề tài môn Điện toán đám mây: "Bulk Server Configuration Management with Systems Manager
(Run Command, State Manager, Patch Manager)" – nhóm DevOps & IaC, làm 1 mình, chạy trên AWS Learner Lab
(us-east-1, dùng LabRole/LabInstanceProfile, không tạo IAM, tag Project/Owner, tối đa 4 EC2 nhỏ).
Dựa trên báo cáo và repo của nhóm học kỳ trước, hãy làm báo cáo tuần 1 và hướng dẫn tôi làm source code tuần 1:
nghiên cứu dịch vụ, thiết kế kiến trúc, vẽ sơ đồ, thiết lập nền tảng (VPC/IAM LabRole/S3...) và gắn tag, đưa vào repo.
```

**Nội dung AI tạo ra:**

```
- Tài liệu nghiên cứu dịch vụ (docs/research/aws-services-study.md) và tài liệu thiết kế kiến trúc.
- Hai sơ đồ: kiến trúc tổng thể (SVG/PNG) và luồng Run Command (Mermaid).
- Template CloudFormation iac/foundation.yaml (VPC, subnet, IGW, SG 0 inbound, S3, CloudWatch Log Group, Parameter Store).
- Các script bash 00–05 (kiểm tra điều kiện, triển khai, xác minh tag/cấu hình, smoke test SSM, dọn dẹp).
- Bản nháp worklog, báo cáo tuần 1 (Word) và hướng dẫn tag/đặt tên.
```

**Phần bạn đã sửa / hoàn thiện** *(điền lại bằng lời của bạn, chỉ ghi những gì đã làm thật)*:

```
[Ví dụ – sửa lại cho đúng thực tế:]
- Đọc lại tài liệu AWS chính thức về Run Command / State Manager / Patch Manager và đối chiếu, chỉnh lại phần nghiên cứu bằng hiểu biết của mình.
- Tự chạy cfn-lint và triển khai stack trên Learner Lab của tôi; sửa [mô tả lỗi/tham số thực tế bạn đã sửa, ví dụ CIDR, tên prefix, bật/tắt S3 Endpoint].
- Chạy 03_verify_foundation.sh và 04_smoke_test_ssm.sh, chụp ảnh minh chứng (Account ID, Region, giờ) và kiểm tra chi phí trên Billing.
- Vẽ lại / chỉnh sơ đồ cho khớp với tài nguyên thực tế đã tạo; [nêu thay đổi cụ thể].
- Có thể giải thích: vì sao SG không cần inbound, vì sao không dùng NAT, Patch Group hoạt động thế nào, vì sao tên Parameter không được bắt đầu bằng "ssm".
```
