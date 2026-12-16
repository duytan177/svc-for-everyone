# UPGRADE-004 · Mode C — language + framework, own-repo detection

Backlog nội bộ, chưa tạo ticket Jira. Tiếp nối [UPGRADE-003](UPGRADE-003.md) · [Tiêu chí](../../docs/specs/SPEC-003.md)

| Việc | Phụ thuộc | Điều kiện nghiệm thu |
| --- | --- | --- |
| Sửa nhận diện repo | UPGRADE-003 C1 | Dự án không có `.git` riêng: không `customize`, không snapshot, profile không ghi SHA của base |
| `--framework <tên>@<XX\|keep>` | UPGRADE-003 C1 | Ghi clue X của framework, đích riêng, 🟡 DECISION khi chưa quyết, spec sai → exit 2 |
| Gợi ý tool theo framework | UPGRADE-003 C2 | Laravel/Spring Boot/Django/Rails… có codemod riêng; không hiện codemod Angular/Next cho mọi dự án Node |
| Mẫu hồ sơ + skill | UPGRADE-003 C2 | Bảng "Ngôn ngữ ↔ framework", thứ tự nâng, checkpoint parity cho từng major trung gian |

Kiểm thử: `bash .agent/scripts/test-upgrade.sh framework` (mục C1b).
