# KHAI BÁO SỬ DỤNG AI – TUẦN 3

## Công cụ AI #1

**Công cụ AI:** Claude (Anthropic)

**Phiên bản / model:** Claude Sonnet 5.6 (`claude-sonnet-5-6`)

**Prompt đã dùng:**

```
Giờ tôi cần làm tuần 3 cho báo cáo điện toán đám mây. Trên hình là nhận xét về tuần 2 của tôi. Theo lời nhận xét
của thầy, hãy làm báo cáo tuần 3 theo yêu cầu. Hướng dẫn cách chạy file và các chỗ cần điền. MD của tuần 3 làm
giống cấu trúc tuần 2. File PDF là file của nhóm trước để tham khảo.
```

**Nội dung AI tạo ra:**

```
- iac/config-standard.yaml, iac/patch.yaml, iac/monitoring.yaml.
- scripts/13–18, lib3.sh; sửa 08_check_session_manager.sh và 05_cleanup_foundation.sh.
- Phân tích ảnh lần chạy đầu của script 08 (4 phiên cách nhau 92 giây) và giả thuyết nguyên nhân.
- Bản nháp worklog, báo cáo Word, README và hướng dẫn commit.
- Đọc ảnh minh chứng, viết nháp kết quả, nhận xét và bảng chi phí.
- Sửa 14_compliance_demo.sh và 18_verify_week3.sh sau khi chạy thử gặp lỗi.
- Viết lại cách diễn đạt của báo cáo, worklog và README; đối chiếu link commit.
```

**Phần em đã sửa / hoàn thiện:**

```
- Tự triển khai và chạy các script trên Learner Lab của tôi (tài khoản 471112863410, us-east-1): 13 (3 PASS), 14 (3 PASS ở lần chạy cuối), 15 (Scan, Install canary và phần còn lại), 16, 17, 08 (8 PASS), 18 (14 PASS).
- Chạy lại 14_compliance_demo.sh nhiều lần, gửi output và bảng lịch sử association để tìm nguyên nhân FAIL.
- Tự chụp ảnh minh chứng, xem chi phí trên Cost Explorer, ghi số giờ, chỉnh sửa báo cáo và commit lên GitHub.
```
