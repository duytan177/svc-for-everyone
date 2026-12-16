# REQ-003 — Nâng phiên bản ngôn ngữ X → XX

## G1 · Phạm vi

Team muốn agent dùng chung một quy trình, chọn công cụ theo dự án khi setup và chỉ phát hành một bản đích. Đo hành vi X trước khi sửa, chạy lại trên XX và giải thích mọi khác biệt. Không chọn sẵn ngôn ngữ, không đổi ngôn ngữ lập trình hay tự nâng mọi thành phần trong repo.

Chưa có dự án đích. Module, phiên bản, dữ liệu thử, hợp đồng nghiệp vụ và yêu cầu hiệu năng được xác định lúc setup. Thiếu thông tin này chặn lần nâng cấp tương ứng, không chặn việc soạn khung.

## G2 · Phạm vi ảnh hưởng

Graphify trên bản sao các script của base ghi nhận 66 nút, 107 cạnh. `setup_one()` có 11 liên kết. Đối chiếu trực tiếp `.agent/scripts/workspace-setup.sh` cho thấy cả luồng một repo, manifest và quét lại đều gọi hàm này.

| Điểm tác động | Rủi ro | Biện pháp |
| --- | --- | --- |
| `detect_stack`, `recommend_skills` | Manifest ở gốc bỏ sót module, công cụ build bị nhận nhầm là mục tiêu | Liệt kê bằng chứng theo đường dẫn, hỗ trợ khai báo thủ công |
| `write_setup_doc` | Ghi đè lựa chọn khi quét lại | Chỉ sinh gợi ý, lưu hồ sơ riêng |
| `reference-snapshot.sh`, G0 | Snapshot tồn tại có thể khác commit cần đo | Kiểm tra SHA, tạo bản chạy cách ly từ đúng commit |
| Workflow, constitution theo dự án, skill, QA | Agent áp dụng nhầm yêu cầu nâng cấp cho dự án mới | Chỉ bật khi có yêu cầu nâng cấp, kiểm thử hồi quy A/B |
| CI, runtime, thư viện, dữ liệu, consumer | Chưa biết tác động cụ thể của XX | Chạy lại G2 cho từng dự án trước chuyển đổi |

Đầu ra đề xuất tại [ADR-003](../adr/2026-12-16-mode-c.md) và [SPEC-003](../specs/SPEC-003.md).
