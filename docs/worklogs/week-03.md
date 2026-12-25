# BÁO CÁO TIẾN ĐỘ TUẦN 3

**Nội dung công việc đã thực hiện**

- File báo cáo tuần 3: https://github.com/huyqt0602/cloud-ssm-fleet-management/blob/main/docs/Bao%20cao%20tuan%203%20-%20SSM%20Fleet.docx
- GitHub Repository: https://github.com/huyqt0602/cloud-ssm-fleet-management
- Thời gian: 21/12/2026 – 27/12/2026 · **Tổng số giờ thực hiện: 9 giờ** (yêu cầu tối thiểu 8 giờ/tuần) – bảng chi tiết ở mục “Số giờ thực hiện” bên dưới.

Ở Tuần 2, em đã dựng xong 4 máy EC2 và kiểm tra được Session Manager, Fleet Manager, Run Command. Sang Tuần 3, em tập trung giữ cho cả 4 máy ở đúng một cấu hình chuẩn, vá hệ điều hành và giám sát kết quả, đồng thời xử lý các điểm thầy đã góp ý.

## 1. Custom SSM Document đọc cấu hình từ Parameter Store

Chương này trình bày cách em mô tả cấu hình chuẩn của fleet bằng một SSM Document tự viết. Giá trị mong muốn được tách khỏi script và lưu ở Parameter Store, nên khi cần đổi cấu hình thì không phải sửa mã.

- Em viết Document `fleetlab-standard-config` theo schema 2.2, dùng chung cho cả hai hệ điều hành. Nhờ điều kiện platformType, máy Linux chạy đoạn shell còn máy Windows chạy đoạn PowerShell.
- Nội dung banner và mức log được đọc từ hai tham số `/fleetlab/dev/app/motd` và `/fleetlab/dev/app/log-level` trên Parameter Store, không ghi cứng trong Document.
- Document có hai chế độ: Enforce ghi lại file cấu hình khi bị sai, còn Audit chỉ kiểm tra và trả mã lỗi 1 nếu phát hiện sai lệch.

**Kết quả:** Script `13_deploy_config.sh` đạt 3 PASS, 0 FAIL. Stack ssmfleet-config được tạo thành công, Document ở trạng thái Active và hỗ trợ cả Windows lẫn Linux, hai association đã được tạo đúng lịch và đúng tag. Hai tham số trên Parameter Store đều ở phiên bản 1, trong đó mức log là INFO.

**Nhận xét:** Chỉ cần một Document là áp được cho cả hai hệ điều hành, việc đổi cấu hình cũng gọn vì chỉ sửa Parameter Store. Ngay sau khi tạo, enforce báo Success nhưng audit báo Failed. Theo em, nhiều khả năng do audit chạy trước khi enforce kịp tạo file trên máy.

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/7dd354c943887dd6f71a82d399320a6086f5f63d

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/4be3c2f492745079af75ed9d545f50a371dea96c

## 2. State Manager theo lịch, theo tag và kiểm tra compliance

Sau khi có Document, em dùng State Manager để áp cấu hình định kỳ cho các máy theo tag, rồi cố ý sửa sai một file để kiểm tra hệ thống có phát hiện và tự khắc phục được hay không.

- Em khai báo hai association trong `iac/config-standard.yaml`: `fleetlab-enforce` và `fleetlab-audit`. Cả hai chạy 30 phút một lần, chọn máy theo tag `Project=SSMFleet`, đặt mức compliance HIGH và ghi output về S3.
- Script `14_compliance_demo.sh` thực hiện lần lượt bốn bước: áp cấu hình chuẩn, sửa sai file `app.conf` trên 4 máy, chạy Audit để phát hiện, rồi chạy Enforce để sửa lại và Audit xác nhận.

**Kết quả:** Em chạy script lúc 04:42 UTC ngày 25/12 và đạt 3 PASS, 0 FAIL. Sau bước Enforce, cả 4 máy đều COMPLIANT. Khi sửa tay file `app.conf`, lần chạy Audit báo Failed trên 4/4 máy và mục Audit chuyển sang NON_COMPLIANT. Sau khi Enforce chạy lại, cả 4 máy trở về COMPLIANT.

**Nhận xét:** Hệ thống phát hiện và khắc phục được sai lệch, tuy nhiên trang Compliance cập nhật chậm hơn lần chạy. Ở bước cuối, Audit đã Success lúc 04:51:28 UTC nhưng phải kiểm tra đến lần thứ 13 mới thấy đủ 4 máy COMPLIANT. Ngoài ra, hai association vẫn tự chạy theo lịch (quanh phút :10 và :40), nên sai lệch sẽ được sửa ở lần chạy kế tiếp dù không ai thao tác.

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/d585facfc6317825f6de8785b5cfa4ab42e0619c

**Commit chỉnh sửa:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/8c1539c120a1e0f393b8936164d20260b84710fd

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/cc62993384cdfa35e14a15632afdf6d7690d2c75

## 3. Patch Manager: patch baseline, Patch Group, Scan và Install có kiểm soát

Chương này trình bày việc vá hệ điều hành bằng Patch Manager. Em quét trước để biết hiện trạng, sau đó mới cài đặt theo hai đợt nhằm hạn chế rủi ro nếu bản vá gây lỗi.

- Em tạo hai patch baseline riêng cho Amazon Linux 2023 và Windows Server, cùng gắn Patch Group `fleetlab-dev`. Bản vá được phê duyệt sau 7 ngày kể từ khi phát hành.
- Lệnh Scan được chạy trên cả 4 máy bằng `AWS-RunPatchBaseline`, chọn máy theo tag Patch Group.
- Khi cài đặt, em vá trước hai máy thử (al2023-01 và win2022-01), thấy thành công mới vá hai máy còn lại. Mỗi lần chỉ xử lý một máy, dừng ngay khi có lỗi và phải gõ YES để xác nhận.

**Kết quả:** Hai patch baseline được gắn vào Patch Group `fleetlab-dev` thành công. Lệnh Scan thành công trên cả 4 máy: mỗi máy Amazon Linux có 155 bản vá đã cài, mỗi máy Windows có 3, không thiếu và không lỗi bản vá nào. Đợt cài thử và đợt cài còn lại đều thành công 2/2 máy. Sau khi cài, cả 4 máy đều Compliant.

**Nhận xét:** Cách cài theo hai đợt hoạt động đúng như dự tính. Do lần Scan không phát hiện bản vá còn thiếu nên bước Install không cài thêm gì. Kết quả này cho thấy quy trình chạy được và các máy đang đạt yêu cầu, nhưng chưa thể hiện được trường hợp vá một máy đang thiếu bản vá.

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/8e8156fc628f7fd553df3674fcb97d22a0b2fe8d

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/ad7ed428a8a9fcad53a83ec9264f4b1f5ca156d8

## 4. Giám sát bằng CloudWatch và đưa EC2 + SSM vào IaC

Để không phải đăng nhập vào từng máy mới biết kết quả, em đưa output về S3 và CloudWatch Logs, đồng thời tạo alarm và dashboard theo dõi chung cho cả fleet.

- Output của Run Command và Patch Manager được ghi về S3 và hai log group `/fleetlab/run-command`, `/fleetlab/patch-manager`.
- File `iac/monitoring.yaml` tạo 7 alarm (lệnh bị lỗi, lệnh không gửi tới máy được, số máy không đạt compliance và trạng thái của 4 máy EC2) cùng dashboard `fleetlab-fleet`.
- Toàn bộ EC2 và cấu hình Systems Manager đều được mô tả bằng CloudFormation, gồm `fleet.yaml`, `config-standard.yaml`, `patch.yaml` và `monitoring.yaml`.

**Kết quả:** Script `16_monitoring.sh` tạo stack ssmfleet-monitoring với 7 alarm và dashboard `fleetlab-fleet`. Để kiểm thử, em sửa sai cấu hình trên 2 máy Linux rồi chạy Audit: lệnh báo Failed và alarm `fleetlab-runcommand-failed` chuyển sang ALARM, 6 alarm còn lại vẫn OK. Output của lệnh có trên CloudWatch Logs và S3, các stack đều ở trạng thái CREATE_COMPLETE.

**Nhận xét:** Khi cấu hình sai, em thấy được ngay trên alarm mà không cần vào máy. Phần còn hạn chế là alarm chưa gắn kênh thông báo, và alarm theo dõi số máy NON_COMPLIANT chưa được thử ở trạng thái ALARM.

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/040e89f91ed3467e64959d80f8bb1b489c155ff6

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/59979b2b381ffd98a6eb5b744efc12681ca676d2

## 5. Tìm nguyên nhân và sửa script 08 (Session Manager)

Ở Tuần 2, script 08 báo 2 FAIL ở lần chạy đầu nhưng em chưa tìm ra nguyên nhân. Chương này trình bày quá trình kiểm tra lại và cách sửa.

- Em xem lại ảnh lần chạy đầu và nhận thấy 4 phiên bắt đầu cách nhau đúng 92 giây (từ 10:58:16 đến 11:02:52 UTC). Như vậy cả 4 phiên đều bị treo và bị lệnh `timeout 90` của script ngắt, kể cả hai máy Windows chỉ báo WARN.
- Em nghi ngờ lệnh timeout thiếu tùy chọn `--foreground` làm phiên bị dừng khi đọc từ terminal. Script `17_diagnose_session.sh` chạy đối chứng hai trường hợp, có và không có tùy chọn này.
- Lỗi exec: "hostname;" xảy ra do SSM Agent chạy trực tiếp chuỗi lệnh mà không qua shell, nên em bọc lệnh bằng `bash -c`.
- Script 08 được sửa để chỉ báo PASS khi lệnh kết thúc bình thường và output có đúng nội dung mong đợi.

**Kết quả:** Kết quả đối chứng cho thấy dùng `timeout 90` thì cả 3 lần đều bị ngắt sau 90 giây (mã 124), còn thêm `--foreground` thì cả 3 lần đều xong sau 1 đến 2 giây. Script 08 sau khi sửa đạt 8 PASS, 0 FAIL, mỗi máy đều trả về tên máy, hệ điều hành hoặc tài khoản ssm-user trong 1 đến 4 giây.

**Nhận xét:** Nguyên nhân treo phiên nằm ở cách script gọi timeout, không phải do SSM Agent hay mạng. Riêng lần chạy lại ở Tuần 2 vẫn thành công dù chưa có `--foreground`, điểm này em chưa giải thích được.

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/788b5beeab7774fedd978a15390ebfe61ba9504a

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/263870092ad35ea88e209ff3ebc03455ae92706a

## 6. Kiểm tra tổng thể và kiểm soát chi phí

Cuối tuần, em kiểm tra lại toàn bộ các thành phần bằng một script chung, dừng fleet và xem chi phí phát sinh trên tài khoản.

- Script `18_verify_week3.sh` kiểm tra các stack, Document, compliance, patch baseline, alarm, dashboard và output trên S3.
- Em cập nhật `05_cleanup_foundation.sh` để xóa được cả ba stack mới của Tuần 3, và dừng fleet sau mỗi buổi làm việc.
- Chi phí được theo dõi trên AWS Cost Explorer, nhóm theo từng dịch vụ.

**Kết quả:** Script `18_verify_week3.sh` đạt 14 PASS, 0 FAIL: ba stack của Tuần 3 đã tạo xong, không máy nào bị NON_COMPLIANT, mỗi máy có 2 association đạt, 4 máy có kết quả patch, đủ 7 alarm, dashboard và output trên S3. Cuối buổi 24/12, cả 4 máy đã được dừng.

**Nhận xét:** Các thành phần đều đạt yêu cầu tại thời điểm kiểm tra. Lần chạy ngày 24/12 có in thông báo Broken pipe do script cắt danh sách S3 bằng lệnh head. Em đã sửa và chạy lại ngày 25/12, kết quả vẫn 14 PASS và không còn thông báo này.

Theo Cost Explorer trong giai đoạn 04/12 đến 25/12/2026, tổng chi phí là 2,20 USD trên 17 dịch vụ. Con số này tính cho cả tài khoản, gồm cả Tuần 1 và Tuần 2, và có thể chưa cập nhật đủ ngày 25/12.

| Nhóm dịch vụ                        | Chi phí (USD) | Tỷ lệ |
| ----------------------------------- | :-----------: | :---: |
| EC2-Other                           |     1,23      |  56%  |
| EC2-Instances                       |     0,81      |  37%  |
| VPC                                 |     0,12      |  5%   |
| CloudWatch                          |     0,03      |  1%   |
| Service Catalog                     |     0,01      | < 1%  |
| Còn lại (S3, Secrets Manager, KMS…) |     0,00      |  0%   |
| Tổng                                |     2,20      | 100%  |

Hai nhóm EC2 chiếm khoảng 93% tổng chi phí. Việc dừng máy chỉ ngừng tính tiền giờ chạy, còn 76 GB ổ đĩa EBS vẫn bị tính phí cho đến khi xóa stack fleet. Vì vậy cuối đợt em sẽ chạy script dọn dẹp. Em chưa tách theo Usage type nên chưa rõ chi tiết của nhóm EC2-Other.

[Ảnh Cost Explorer](../../evidence/week3/06c_cost_explorer.png)

**Commit mã nguồn:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/d275bf9fdc4ae161e29301936f0d77ff11a3e6f4

**Commit chỉnh sửa:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/6a2e320703f5d727e0c777c29b42daad465004aa

**Commit minh chứng triển khai:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/90c5ec49d196d8d0dfceab1a327fecfb14e35b88

## 7. Tài liệu, worklog và báo cáo tuần 3

- Cập nhật README, roadmap, README của `scripts/` và `evidence/week3/`.
- Viết worklog, báo cáo Word và khai báo AI.

**Commit tài liệu:** https://github.com/huyqt0602/cloud-ssm-fleet-management/commit/01a1614b519d335a6dcc29e1f5cd64ecbd1f671e

## Số giờ thực hiện

| Ngày  | Mã việc | Số giờ | Nội dung                                                               |
| :---: | :-----: | :----: | ---------------------------------------------------------------------- |
| 24/12 |  W3-01  |   1    | Viết Document, khai báo Parameter Store, triển khai và chụp minh chứng |
| 25/12 |  W3-02  |   1    | Kiểm tra compliance với State Manager                                  |
| 24/12 |  W3-03  |   1    | Tạo patch baseline, Scan, Install và xem compliance                    |
| 24/12 |  W3-04  |   1    | Tạo alarm, dashboard và kiểm thử cảnh báo                              |
| 24/12 |  W3-05  |   1    | Tìm nguyên nhân và sửa script 08                                       |
| 24/12 |  W3-06  |   2    | Kiểm tra tổng thể, dọn dẹp và xem chi phí                              |
| 25/12 |  W3-07  |   2    | Viết worklog, báo cáo, commit và push Git                              |
|       |         | **9**  | **Tổng (yêu cầu ≥ 8 giờ/tuần)**                                        |

## Sự cố gặp phải và cách xử lý

| Sự cố                                                     | Nguyên nhân                                                                                                                                              | Cách xử lý                                                                                                            |
| --------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| Script 08 ở Tuần 2 mở 4 phiên nhưng không trả về kết quả. | Lệnh timeout ngắt phiên sau 90 giây. Đối chứng cho thấy thiếu `--foreground` thì treo cả 3 lần.                                                          | Dùng timeout `--foreground` và in mã thoát, thời gian của từng phiên.                                                 |
| Script báo PASS dù phiên in lỗi exec: "hostname;".        | Lệnh không chạy qua shell, còn script chỉ kiểm tra việc mở và đóng phiên.                                                                                | Bọc lệnh bằng `bash -c` và đối chiếu với output thực.                                                                 |
| Script 14 báo FAIL ở hai lần chạy đầu (24/12 và 25/12).   | Compliance cập nhật trễ. Lần 25/12, lịch tự chạy lúc 03:10 UTC còn sửa mất sai lệch trước khi kịp kiểm tra. Nguyên nhân lần 24/12 em suy đoán là do trễ. | Tăng thời gian chờ lên khoảng 10 phút, hiện tiến độ và chỉ chạy ngay sau một lần chạy theo lịch. Chạy lại đạt 3 PASS. |
| Script 18 in thông báo Broken pipe.                       | Lệnh head đóng đường ống khi aws s3 ls còn đang ghi.                                                                                                     | Đổi sang `list-objects-v2` với `--max-items 1`.                                                                       |

## Kế hoạch tuần 4

- Kiểm thử toàn bộ quy trình từ đầu đến cuối: áp cấu hình, tạo sai lệch, tự sửa, vá và cảnh báo.
- Cập nhật chi phí cuối đợt, tách theo Usage type và đề xuất cách giảm chi phí.
- Dọn dẹp tài nguyên bằng `05_cleanup_foundation.sh` và chụp minh chứng.
- Hoàn thiện báo cáo cuối kỳ và quay video demo.

## Khai báo sử dụng AI

Em có sử dụng Claude (Anthropic), model Claude Sonnet 5.6, trong quá trình làm Tuần 3.

| Hạng mục công việc                                  | Công cụ AI        | Nội dung yêu cầu (tóm tắt)                                                             | Em kiểm tra và điều chỉnh                                                |
| --------------------------------------------------- | ----------------- | -------------------------------------------------------------------------------------- | ------------------------------------------------------------------------ |
| Template CloudFormation (Document, patch, giám sát) | Claude Sonnet 5.6 | Làm Tuần 3 theo nhận xét của thầy.                                                     | Tự triển khai trên Learner Lab, kiểm tra trên Console và bằng script 18. |
| Script 13 đến 18                                    | Claude Sonnet 5.6 | Viết script triển khai, kiểm thử và hướng dẫn cách chạy.                               | Tự chạy trên CloudShell, đối chiếu output và chụp minh chứng.            |
| Tìm lỗi và sửa script 08, 14, 18                    | Claude Sonnet 5.6 | Gửi ảnh output khi script bị lỗi và hỏi cách xử lý.                                    | Chạy lại nhiều lần, gửi lịch sử association để xác định nguyên nhân.     |
| Báo cáo, worklog, README                            | Claude Sonnet 5.6 | Viết nháp, phân tích ảnh minh chứng, bổ sung kết quả, nhận xét và chỉnh cách diễn đạt. | Cung cấp số liệu và ảnh, điền link commit, chỉnh sửa và commit.          |

Chi tiết: [week-03-ai-declaration.md](week-03-ai-declaration.md)

Em đã tự triển khai, chạy và kiểm thử các tài nguyên trên tài khoản AWS Academy Learner Lab của mình, và có thể giải thích cấu hình, mã nguồn khi vấn đáp.
