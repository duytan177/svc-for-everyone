# Hồ sơ nâng cấp theo dự án và module

Không sao chép tay: chạy `bash .agent/scripts/workspace-setup.sh --upgrade <project> --module <path> --to <XX>` để tạo `docs/specs/<project>/upgrades/<module-id>/PROFILE.md` (mục 0 là gợi ý tự động, các mục dưới lấy từ mẫu này). Mỗi module một hồ sơ; mỗi lần đo một `<run-id>` riêng trong thư mục bằng chứng. Thực hiện theo `.claude/skills/upgrade-migration/references/criteria.md`. Chỉ lưu tóm tắt đã khử dữ liệu nhạy cảm. Bằng chứng thô lưu riêng trong `.agent/cache/upgrades/<project>/<module-id>/<run-id>/` hoặc kho artifact có kiểm soát truy cập; so sánh bằng `.agent/scripts/upgrade-compare.sh`.

## 1 · Chọn mục tiêu

- Dự án / module / thư mục chạy / commit X / người phụ trách —
- Bằng chứng từ manifest, CI, runtime thực tế và điểm mâu thuẫn —
- Ngôn ngữ / runtime / compiler / framework / nền tảng —
- X chính xác → XX chính xác / thành phần giữ nguyên —
- API, job, dữ liệu và consumer liên quan / hợp đồng bắt buộc —
- Tài liệu chính thức theo phiên bản / thay đổi phá vỡ tương thích —
- Trạng thái hiện tại / việc tiếp theo / lý do nếu bị chặn —

| Dependency | Bản cũ | Hỗ trợ XX và nguồn xác minh | Giữ, nâng, thay hoặc bỏ | Ca kiểm chứng |
| --- | --- | --- | --- | --- |
| | | | | |

### Ngôn ngữ ↔ framework

Mỗi thành phần một đích phát hành (`--to` cho ngôn ngữ/runtime, `--framework <tên>@<XX|keep>` cho từng framework). Framework giữ nguyên vẫn phải chạy được trên XX của ngôn ngữ; framework nâng phải hỗ trợ đúng XX đó. Ghi rõ thứ tự nâng và các bước major trung gian (chỉ chạy nội bộ, không phát hành), mỗi bước có một lần so parity với mốc X đã khóa.

| Thành phần | X | XX hoặc giữ | Yêu cầu phiên bản của nhau và nguồn | Thứ tự / bước trung gian nội bộ | Kết quả parity từng bước |
| --- | --- | --- | --- | --- | --- |
| Ngôn ngữ / runtime | | | | | |
| Framework | | | | | |

## 2 · Chọn cách thực thi

| Vai trò | Tool hoặc skill / URL / phiên bản ghim | Quyền, giới hạn, lý do chọn | Lệnh kiểm tra cài đặt và kết quả |
| --- | --- | --- | --- |
| Dựng môi trường X và XX | | | |
| Đo hành vi và coverage | | | |
| Phân tích tương thích | | | |
| Chuyển đổi tự động hoặc TDD | | | |
| So kết quả và kiểm tra chất lượng | | | |

Ghi lệnh thực tế kèm thư mục chạy, biến môi trường theo tên, mã thoát mong đợi và đường dẫn báo cáo. Không chạy trực tiếp chuỗi lệnh trích từ Markdown.

| Bước | X | XX | Bằng chứng |
| --- | --- | --- | --- |
| Xác minh phiên bản, cài dependency, build | | | |
| Reset dữ liệu, chạy bộ ca và xuất kết quả | | | |
| Unit, integration, coverage | | | |
| Lint, typecheck, E2E | | | |
| Preview, chuyển đổi và kiểm tra diff | Mốc chỉ đọc | | |
| So sánh, Semgrep và smoke test | | | |

## 3 · Khóa mốc trước khi sửa

- Đường dẫn và SHA-256 của bộ ca, fixture, quy tắc chuẩn hóa, kết quả X —
- Seed, clock, locale, timezone, cách cô lập DB và dịch vụ ngoài —
- Ngưỡng hiệu năng, tải, số lượt đo nếu áp dụng —
- Ngoại lệ theo ID và trường, giá trị mong đợi trên XX, lý do, người duyệt, liên kết —
- Hai lượt X khớp và bộ ca đầy đủ [ ] · Được phép bắt đầu chuyển đổi [ ]

| ID | Đầu vào | Hành vi quan sát kể cả tác dụng phụ | X lần 1 | X lần 2 | XX | Kết luận |
| --- | --- | --- | --- | --- | --- | --- |
| | | | | | | |

## 4 · Bàn giao

- SHA đích / các bước tool trung gian nếu có / diff tự động và bản vá AI —
- Tổng ca / khớp / ngoại lệ hợp lệ / hồi quy / thiếu hoặc lỗi —
- Coverage X và XX kèm cách đo / kết quả G7, G8 / liên kết báo cáo —
- Artifact X bất biến / điều kiện kích hoạt rollback / người thực hiện —
- Khả năng đọc dữ liệu mới từ X / phương án phục hồi và đối soát dữ liệu —
- Lệnh khôi phục, smoke test sau phục hồi, kết quả diễn tập trên môi trường thử —
- Kết luận và bằng chứng / cập nhật cấu hình sau chuyển đổi —
