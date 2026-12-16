# Mode C — Tiêu chí nâng cấp X → XX

Luật vận hành của skill `upgrade-migration`. Hồ sơ từng module sinh từ [mẫu hồ sơ](../../../../docs/specs/upgrade-profile-template.md) bằng `workspace-setup.sh --upgrade`; đo parity bằng `.agent/scripts/upgrade-compare.sh`.

## Quy trình cho một dự án

| Giai đoạn | Agent thực hiện | Điều kiện đi tiếp |
| --- | --- | --- |
| AC1 · G0–G1 | Onboard dự án cũ. Đọc manifest, lockfile, cấu hình build, container, CI và lệnh in phiên bản tại từng module. Phân biệt ngôn ngữ, runtime, compiler, framework, công cụ phụ trợ. Ngôn ngữ (`--to`) và từng framework (`--framework <tên>@<XX|keep>`) có đích riêng; framework phát hiện được mà chưa quyết định giữ hay nâng thì hỏi trước G2. Dự án không có `.git` riêng không được lấy SHA của repo base. | Có đường dẫn module, SHA sạch, X thực đo ở môi trường đại diện và XX cụ thể. Nếu nhiều ứng viên, bằng chứng mâu thuẫn hoặc thiếu đích, hỏi đúng phần thiếu. Cho nhập thủ công ngôn ngữ lạ. |
| AC2 · G2–G4 | Dùng graph tìm caller, API, job, dữ liệu và consumer chịu ảnh hưởng. Tra hướng dẫn chính thức cho mọi thay đổi phá vỡ tương thích trong khoảng X → XX. Điền ma trận dependency và hồ sơ công cụ. | Có cách build, đo và khôi phục. Mọi dependency chặn XX có phương án. Ghi ngoại lệ chuyển tiếp trong constitution dự án, ADR khi cần. |
| AC3 · G5–G6 | Chia task theo module. Đối chiếu spec, task, lệnh, danh sách ca và tiêu chí so sánh. Sau G6, dựng hai môi trường độc lập. Bổ sung characterization test ở bộ thử riêng trước khi sửa mã ứng dụng. | Chạy X hai lần từ cùng trạng thái sạch, tất cả ca bắt buộc ổn định, lưu kết quả và khóa checksum. Thiếu mốc hoặc test đỏ thì xử lý riêng trước khi nâng. |
| AC4 · Thực thi | Tạo worktree từ SHA đã đo. Chạy công cụ ở chế độ xem trước hoặc trên bản sao tạm. Rà diff, cập nhật runtime, dependency, lockfile, CI và image. Agent sửa phần còn lại theo từng lỗi có test tái hiện. | Có nhật ký thay đổi, build XX thành công, xác minh phiên bản thực tế. Chỉ có một đích phát hành. |
| AC5 · G7 | Dùng lại bộ ca, fixture, seed và quy tắc so sánh đã khóa. Chạy XX, so từng ca, chạy lại sau sửa. | Đủ ca, không có khác biệt chưa duyệt. Coverage XX đo được ≥80%, build, unit, integration, lint, typecheck và E2E đạt. Dùng Playwright cho UI. |
| AC6 · G8–G9 | Semgrep chạy thành công, 0 High/Critical, review diff và diễn tập rollback. Đính kèm báo cáo vào PR. | Có bằng chứng phục hồi. Sau merge cập nhật tri thức, sau chuyển đổi thành công chốt XX trong cấu hình dự án. |

## Chọn công cụ và skill bên ngoài

1. Ưu tiên lệnh đã dùng trong CI và công cụ chính thức hỗ trợ đúng cặp phiên bản. Kiểm tra tài liệu phát hành, khả năng chạy ngoại tuyến, license, quyền ghi, dữ liệu gửi ra ngoài và khả năng chạy lại. Ghim phiên bản hoặc commit của công cụ và skill được chọn.
2. Chỉ kích hoạt cho module đã chọn. Đọc hướng dẫn skill trước khi dùng, giới hạn quyền trong bản sao thử nghiệm. Skill có thể đề xuất bản vá. Lệnh chạy thực tế và báo cáo quyết định kết quả.
3. Không có skill phù hợp thì dùng CLI và checklist. Không có CLI chuyển đổi thì agent sửa bằng TDD. Nếu không có đường nâng cấp khả thi hoặc không dựng được X, báo rõ bước bị chặn. Không suy đoán kết quả.

## Quy tắc đo

- Ca thử bao gồm luồng chính, biên, lỗi và tác dụng phụ. So mã trả về, kiểu dữ liệu, nội dung, thay đổi DB, file, sự kiện và số lần gọi dịch vụ theo hợp đồng. Dùng dữ liệu giả hoặc đã khử định danh, đặt lại DB và mock dịch vụ ngoài trước mỗi lượt.
- Cố định đồng hồ, múi giờ, locale, seed. Chỉ chuẩn hóa trường biến động đã liệt kê trước. Nếu thay đổi bộ ca, fixture, SHA nguồn hay quy tắc thì tạo lần đo X mới. Không ghi đè mốc để làm xanh test.
- Mỗi ID phải xuất hiện đúng một lần mỗi lượt. Thiếu, thừa, trùng, skip, timeout, lỗi chạy hay sai checksum đều chặn. Phân loại từng ca thành khớp, khác biệt có phê duyệt cụ thể hoặc hồi quy. Báo tỷ lệ khớp trên tổng ca bắt buộc, tách riêng ngoại lệ và coverage. Nếu có ngân sách hiệu năng, đo cùng tải và tài nguyên, so theo ngưỡng đã chốt.
- Ví dụ 100 ca, 98 khớp, 1 thay đổi đã duyệt và 1 sự kiện bị gửi hai lần thì chặn dù coverage XX đạt 92%. Sửa lỗi gửi trùng rồi chạy lại toàn bộ. Không tự duyệt ngoại lệ.
