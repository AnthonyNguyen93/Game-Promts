# VỰC XANH (`game3d/`) — Godot 4.7.2 Prototype

Dự án 3D góc nhìn thứ nhất độc lập theo tài liệu thiết kế [../docs/VUC_XANH_GAME_DESIGN_HANDOFF.md](../docs/VUC_XANH_GAME_DESIGN_HANDOFF.md).
Prototype 2.5D cũ (**Abyss Haven**) ở thư mục gốc được giữ nguyên hoàn toàn (`npm start`, `npm test`, save key `abyss_haven_save_v1`).

## Yêu cầu môi trường

- **Godot Engine:** `4.7.2.stable.official` (bản Standard GDScript, không dùng Mono).
- Trên Windows có thể cài qua winget:
  ```powershell
  winget install --id GodotEngine.GodotEngine --exact
  ```

## Cách chạy và kiểm tra

Đứng tại thư mục gốc repository hoặc dùng `--path game3d`:

```powershell
# Kiểm tra import tài nguyên
godot --headless --path game3d --import

# Chạy smoke test tự động (logic khí thở, đa FPS 30/120, tạm dừng, xuống nước/lên bờ, RayCast3D)
godot --headless --path game3d --script res://tests/smoke_test.gd

# Chạy game trực tiếp (Windows)
godot --path game3d
```

## Điều khiển P1

- `W A S D`: Đi bộ trên đảo / bơi dưới biển
- `Chuột`: Nhìn / ngắm
- `Shift`: Chạy nhanh / bơi nhanh (tiêu hao thể lực và tăng tiêu hao khí `1.3x`)
- `Space`: Nhảy trên cạn / bơi lên (hoặc leo lên bến tàu, bãi cát)
- `Ctrl`: Bơi xuống
- `E`: Nhặt / tương tác theo hướng nhìn
- `Esc`: Tạm dừng (đóng băng thời gian mô phỏng, mở tuỳ chọn rung camera & giới hạn FPS thử nghiệm)

## Cấu trúc thư mục (`game3d/`)

- `scripts/data/game_config.gd`: Hằng số cân bằng có đơn vị rõ (`m`, `s`, `m/s`), bảng màu, vật phẩm mẫu P1, đường dẫn save riêng (`user://vuc_xanh_save_v1.json`).
- `scripts/core/survival_model.gd`: Logic thuần tính khí thở, độ sâu, máu, thể lực, ước tính khí quay về và tạm dừng (tách khỏi UI).
- `scripts/core/input_setup.gd`: Khai báo mapping phím cho bản 3D PC.
- `scripts/core/audio_synth.gd`: Bộ tạo âm thanh đơn giản bằng `AudioStreamGenerator` (tự bỏ qua an toàn ở chế độ headless).
- `scripts/world/island_world.gd`: Sinh địa hình đảo, bãi cát, cầu tàu có ram lên xuống, đầm phá, rạn đá, vòm đá, xác tàu nhỏ gợi hướng nhìn và vùng nước `Area3D`.
- `scripts/world/interactable_item.gd`: Vật thể tương tác bằng `RayCast3D` (layer riêng để không gây kẹt di chuyển).
- `scripts/player/player_controller.gd`: `CharacterBody3D` đi/bơi/lên bờ liên tục, `RayCast3D` ngắm tương tác, chống bắn nhầm khi đóng pause.
- `scripts/ui/dive_hud.gd`: HUD máy tính lặn tối giản tiếng Việt, la bàn chỉ hướng cầu tàu và menu tạm dừng.
- `tests/smoke_test.gd`: Kiểm tra tự động không giao diện (`SceneTree`).
