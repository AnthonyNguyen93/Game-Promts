# Cloud · Chuẩn bị chuyến lặn đầu (2026-12-03)

- Nhánh `feat/vucxanh-visual-playtest`, tiếp tục từ `d241697b69556cc616106a5c606677a268128398`. Chỉ sửa dự án Godot `VucXanh/`.
- HUD hướng dẫn dựng từng món và hiện lượng vật liệu còn thiếu. Lúc mới chơi có chỉ dẫn dừa và suối Tây Bắc. Khi trại đủ, HUD báo hướng và khoảng cách ngang tới xuồng cứu hộ, cùng ba thứ nên mang về: mô-đun cắt, đồng và cao su. Nếu thiếu thạch anh để chế máy cắt, mục tiêu chỉ vùng vòm đá.
- Đồng hồ hiện lượng khí trong bình cả khi ở trên mặt nước, nhắc nạp nếu sắp cạn và hiển thị thời gian thở ước tính ở độ sâu hiện tại khi lặn. Cảnh báo dưới nước vẫn có dự phòng để ra khỏi khoang. Nạp save v2 giữ lượng khí đã lưu: ca hồi quy ghi 100 giây trong bình lớn, bản cũ đọc thành 165 giây, bản sửa đọc đúng 100 giây. Chế bình mới và dùng trạm bơm vẫn hoạt động.
- Kiểm tra bằng Godot `4.7.2.stable.official.ed1daf0bf`, dữ liệu XDG tạm và save của từng suite cách ly. Từ gốc repo chạy `godot --headless --path VucXanh --import`, rồi `godot --headless --path VucXanh --script res://tests/<suite>.gd`. Mốc ban đầu 90/90. Sau sửa: `route_smoke_test` 13/13, `collision_repro_test` 22/22, `full_game_suite_test` 34/34, `save_isolation_test` 24/24. Import lần đầu trên checkout chưa có cache báo thiếu font đã nhập; import tiếp theo sạch sau khi Godot tạo cache.
- Điều khiển trực tiếp cửa sổ Cloud với save riêng: vào Chơi mới, đi ở bãi và mở chế độ xây trên bản cũ; trên bản sửa đọc chi phí nền và bình đầy, đi ra đầm cạnh cầu tàu, lặn tới độ sâu hiển thị 2,5 m rồi trồi lên và bơi về phía cầu tàu. Đã thấy bình còn 110/120 giây sau khi trồi. Chưa hoàn thành bằng tay các bước kiếm đồ ăn/nước, dựng trại, lấy đồ ở xuồng hoặc đi hết tàu đắm và tháp. Đường mở khoang, lấy lõi và sửa tháp đã qua suite tự động.
- Mở bản mới bằng `godot --path VucXanh` từ nhánh này. Chưa dựng bản Web hay cập nhật Site trong phiên Cloud. Việc tiếp theo là chơi tay trọn tuyến từ save mới, ghi lượng khí và đồ mang về ở xuồng, rồi kiểm tra xem bàn chế tạo, trạm bơm và bình lớn có tạo ra lựa chọn rõ ràng cho chuyến sau.

---

# Tiếp tục Vực Xanh trên cloud

Dùng repo `AnthonyNguyen93/Game-Promts`, nhánh `feat/vucxanh-visual-playtest`, thư mục Godot `VucXanh/`. Đây là bản 3D có asset, HUD và công cụ dựng web hiện hành. Các mục lịch sử bên dưới vẫn ghi tên nhánh cũ ở thời điểm bàn giao.

- Đọc [README dự án](VucXanh/README.md) để mở bằng Godot 4.7.2, chạy kiểm tra và xuất bản Windows hoặc Web. Nguồn luật chơi chính nằm trong `VucXanh/scripts/data/game_config.gd`. Đặc tả thiết kế tại [docs/VUC_XANH_GAME_DESIGN_HANDOFF.md](docs/VUC_XANH_GAME_DESIGN_HANDOFF.md).
- Dựng web với `node VucXanh/tools/export-web.mjs` từ thư mục gốc. Cần Node.js 20 trở lên và export templates đúng phiên bản Godot. Đầu ra mặc định ở `VucXanh/build/web`.
- Bản sao sạch trên Windows đã import và xuất Web thành công. Đã xác thực WebAssembly sau giải nén và cấu hình dự án trong gói PCK. Bốn bộ kiểm tra headless qua 90/90 ca, gồm đường lặn, va chạm, toàn bộ vòng chơi và cách ly save.
- [Link chơi thử 3D](https://vuc-xanh-playtest.kh-ng-gian-l-1577.chatgpt.site/) là Site riêng đã xuất bản. Đã xem cảnh đảo từ link và thử Chơi mới, di chuyển, mở túi đồ trên bản xuất web. Hướng dẫn cập nhật đúng Site nằm trong README dự án.
- Save Windows dùng `user://vuc_xanh_v2_save.json` và backup. Save web nằm trong bộ nhớ của trình duyệt theo địa chỉ Site. Bàn giao này đồng bộ dự án và dữ liệu thiết kế. Tiến trình đã chơi trên một máy dùng dữ liệu của trình duyệt hoặc máy đó.
- Việc tiếp theo là chơi trọn vòng sinh tồn bằng tay để cân bằng nhịp đi lặn, xây căn cứ và hoàn thành tháp tín hiệu.

---

# VỰC XANH — bản chơi thử mỹ thuật

Dự án Godot nằm tại `VucXanh/`. Bản này thay bộ ảnh tay/công cụ và icon vật phẩm, thêm chất liệu gỗ, vải và đá mới, cùng mô hình tán dừa, san hô và cá. HUD tách riêng mục tiêu, la bàn và cảnh báo. Menu túi đồ và chế tạo có mục xem trước, công dụng và nguyên liệu thiếu. Trong chế độ xây, lăn chuột đổi mẫu.

Save v2 dùng định dạng cũ. Bản này kiểm tra dữ liệu trước khi nạp, dùng file tạm khi ghi và cho tiếp tục từ backup phù hợp. Chơi mới hoặc tải thành công sẽ bật lại autosave. Các bộ test chạy với thư mục dữ liệu riêng.

Đã kiểm tra trên Godot 4.7.2: route 10/10, gameplay 34/34, va chạm 22/22, save 24/24 và cửa sổ Vulkan 1280 × 720 trên GTX 1050 Ti 17/17. Đã xem các cảnh căn cứ, vòm đá, khoang tàu và menu chế tạo. Thời lượng chơi và cảm giác điều khiển qua một lượt chơi tay còn cần đánh giá.

Preset `Windows` xuất file `VucXanh.exe` chạy độc lập. Hướng dẫn ở `VucXanh/README.md`.

---

# Session Handoff — VỰC XANH (`VucXanh/` Vertical Slice & `game3d/`) + Abyss Haven Reference

**Last updated:** 2026-12-03  
**PR Branch:** `feat/vucxanh-survival-vertical-slice` (branched from `origin/main` at `369df27`)  
**Design Spec:** [docs/VUC_XANH_GAME_DESIGN_HANDOFF.md](docs/VUC_XANH_GAME_DESIGN_HANDOFF.md)

---

## 0. VỰC XANH (`VucXanh/`) — Playable Survival & Base-Building Vertical Slice

- **Actual Path Verified:** Located inside `VucXanh/` (`D:\Game Promts\VucXanh` in the main workspace; note older draft notes mentioning `D:\VucXanh` do not exist on disk). Synchronized cleanly onto `feat/vucxanh-survival-vertical-slice` without altering `game3d/` or root Abyss Haven files.
- **Standalone Project:** Godot Engine `4.7.2.stable.official.ed1daf0bf` (`Forward Plus`), launchable via `VucXanh/CHOI_VUC_XANH.bat` (`%~dp0` project path).
- **Save Isolation & Corrupt-Save Protection (`scripts/core/save_manager.gd`, `scripts/main.gd`):**
  - `SaveManager.save_path` / `backup_path` are configurable; `SaveManager.configure_test_run("<run_id>")` redirects test saves into `user://tests/<run_id>/` and `cleanup_test_run()` removes only test artifacts.
  - `SaveManager.load_state_detailed()` validates parsed save schemas, recovers automatically from `.bak.json` on corrupt primary saves without promoting corrupt primaries or erasing files, and `MainScene.continue_saved_game()` aborts safely without calling `start_new_game()` or overwriting corrupt saves when both primary and backup are unreadable.
- **Verification Results (`VucXanh/`, Godot `4.7.2.stable.official`, exit codes checked individually):**
  - `tests/collision_repro_test.gd` (`--headless`): **22/22 PASS (`EXIT_CODE=0`)** covering terrain/boulder/arch/shipwreck hull, stairs & doorway seams, locked vs cut cargo hatch, and pre-save/post-load modular house walls/stairs/doorways.
  - `tests/collision_repro_test.gd -- --inject-defect` (`--headless`): **15 passed / 2 failed (`EXIT_CODE=1`)** proving pass-through defects cause a deterministic test failure.
  - `tests/route_smoke_test.gd` (`--headless`): **10/10 PASS (`EXIT_CODE=0`)**.
  - `tests/full_game_suite_test.gd` (`--headless`): **34/34 PASS (`EXIT_CODE=0`)** covering inventory weight/transfers, cancel/dismantle/relocate refunds, station crafting, save/reload chest & station reuse, locked/cut hatch collisions, and Signal Tower repair.
  - `tests/save_isolation_test.gd` (`--headless`): **21/21 PASS (`EXIT_CODE=0`)**, proving real `user://vuc_xanh_v2_save.json` & `.bak.json` SHA256 hashes remain byte-for-byte identical across isolated runs, abort cleanup, and corruption tests.
  - `tests/windowed_verify_test.gd` (Windowed Forward+ Vulkan GPU `1280×720`, `NVIDIA GeForce GTX 1050 Ti`): **17/17 PASS (`EXIT_CODE=0`)**.
- **Human Playtest Status:** Automated headless and automated windowed Vulkan GPU tests passed; full 2–3 hour manual human playthrough has not yet been executed in this session.

---

# Session Handoff — VỰC XANH (P0 & P1) + Abyss Haven Reference

**Last updated:** 2026-11-25  
**Branch:** `main` (`https://github.com/AnthonyNguyen93/Game-Promts.git`)  
**Design Spec:** [docs/VUC_XANH_GAME_DESIGN_HANDOFF.md](docs/VUC_XANH_GAME_DESIGN_HANDOFF.md)

---

## 1. VỰC XANH (`game3d/`) — P0 & P1 Status

### P0 Decisions (Locked)
- **Runtime & Engine:** **Godot Engine `4.7.2.stable.official.ed1daf0bf`** (`Forward Plus`, GDScript).
- **Reference PC:** Windows Desktop offline (`Intel Core i7-8700`, `NVIDIA GeForce GTX 1050 Ti 4 GB`, `15.9 GB RAM`).
- **Isolation:** `game3d/` is independent from root **Abyss Haven** (`index.html`, `src/`, `styles/`, `tests/`, `abyss_haven_save_v1`). Save target for VỰC XANH is `user://vuc_xanh_save_v1.json`.
- **Vietnamese Font:** Bundled `NotoSans-Regular.ttf` / `NotoSans-Bold.ttf` (`game3d/assets/fonts/`, SIL OFL 1.1; verified 0 missing Vietnamese glyphs).

### P1 Implemented (`game3d/`)
- `scripts/data/game_config.gd`: Unit-named balance constants (`m`, `s`, `mps`, `mps2`), palette, starter items.
- `scripts/core/survival_model.gd`: Frame-rate-invariant `SurvivalModel` (`360s` O2, `1.3x` fast swim with stamina exhaustion lockout, `simulation_dt` frozen on pause, `+30%` conservative return warning, gradual O2 starvation & respawn).
- `scripts/world/island_world.gd` & `interactable_item.gd`: Seeded low-poly island, beach, wooden pier with flush shore ramp & sea-end boarding ramp, beacon lantern, rock archway, sunken rowboat clue, `WaterVolume` `Area3D`, two-sided water shader, underwater fog, 12 `InteractableItem` nodes.
- `scripts/player/player_controller.gd`: `CharacterBody3D` walk/jump/swim/pier-climb-out, mouse look, `RayCast3D` look-at interaction, `Esc` pause click-guard.
- `scripts/ui/dive_hud.gd`: Vietnamese dive-computer HUD, return bearing indicator, non-flashing warning banner, pause menu with camera-bob toggle & FPS cap test toggle.

### Verification Status (P0 & P1)
- **Automated Headless Import & Smoke Tests:**
  - `godot --headless --path game3d --import` -> `EXIT_IMPORT=0`.
  - `godot --headless --path game3d --script res://tests/smoke_test.gd` -> **4/4 passed (`EXIT_TEST=0`)** (30/45/120 FPS invariance, pause freeze, return warning & gradual drowning, real `MainScene` pier/water/ramp climb-out/`RayCast3D` pickup).
- **Automated Windowed GPU Input/Camera Check (non-headless Vulkan 1.3.280 Forward+, FXAA, GTX 1050 Ti):**
  - Synthetic mouse motion, `WASD`/`Space`/`Ctrl`/`E`/`Esc` input dispatch -> **`P1_LIVE_GPU_CHECK_PASSED` (`EXIT_LIVE=0`)**.
  - Post-warmup frame-time measurements (240 frames/scene, separated from screenshots):
    - `1280×720` Island: `avg 12.51 ms` (`79.9 FPS`, `min 1.91`, `p95 29.79`, `max 31.68`, `0` hitches > 33.3ms).
    - `1280×720` Underwater: `avg 19.15 ms` (`52.2 FPS`, `min 2.94`, `p95 31.44`, `max 44.82`, `2` hitches > 33.3ms).
    - `1920×1080` Island: `avg 27.19 ms` (`36.8 FPS`, `p95 51.95`, `max 61.45`, `60` hitches > 33.3ms under windowed DWM).
    - `1920×1080` Underwater: `avg 30.50 ms` (`32.8 FPS`, `p95 35.09`, `max 46.75`, `84` hitches > 33.3ms).
- **Human Playtest Status:** **Chưa có người thật chơi thử trực tiếp bằng chuột/bàn phím ngoài cửa sổ** (toàn bộ kiểm tra trên là tự động hóa; cần người chơi mở `godot --path game3d` đánh giá cảm giác thực tế).

### Next Step: P2 (Survival Food/Water, Weight Inventory, Storage & Crafting)

---

# Session Handoff — Abyss Haven (Version 1)

**Last updated:** 2026-11-25  
**Branch:** `main` (`https://github.com/AnthonyNguyen93/Game-Promts.git`)

---

## What Is Built (Version 1 Complete)

1. **Core Game Loop (`index.html`, `src/main.js`, `server.mjs`)**:
   - Playable Version 1 running at `http://127.0.0.1:4173` via `npm start` (`node server.mjs`, zero dependencies).
   - Start screen, real-time 60fps loop, keyboard + mouse controls, `localStorage` autosave (`abyss_haven_save_v1`), and reset option.
2. **Spacious Procedural Pixel World (`src/world/worldGen.js`, `src/world/worldQuery.js`)**:
   - `240 × 180` tiles (`3840 × 2880` virtual px) with Starter Island + Pier, Sunlit Coral Reef, 3 explorable Sunken Shipwrecks, Twilight Trenches, Abyssal Vault, hydrothermal Air Bubble Vents, and guaranteed vertical swim shafts.
   - 29 Treasure Chests including 5 unique Relic Chests (`Captain Compass`, `Royal Amphora`, `Tidal Astrolabe`, `Abyssal Crown`, `Heart of the Deep`).
3. **Gameplay & Combat (`src/entities/diver.js`, `src/entities/enemies.js`, `src/entities/pickups.js`)**:
   - Surface walking/jumping + underwater 360° swimming + `Shift`/`Space` dash + smooth water-exit hop back onto pier/beach.
   - Tethered Harpoon (aim with mouse or `J`) for both mining nodes and fighting 6 enemy types (`Spiny Puffer`, `Reef Shark`, `Silver Barracuda`, `Volt Jellyfish`, `Abyssal Tiger Shark`, and `Dread Angler Leviathan` boss).
   - Oxygen drain by depth biome, rising air bubbles, auto-banking cargo on surface, and rescue penalty (keeps base & ~65% of unbanked haul).
4. **Surface Base Building & Upgrades (`src/core/state.js`, `src/ui/hud.js`)**:
   - 6 visible surface buildings on the island/pier (`Dive Cabin`, `Oxygen Station`, `Gear Workshop`, `Storage Vault`, `Sonar Beacon`, `Bio-Kelp Planter`), each upgradeable Lv.1–3.
   - 5 upgradeable diving gear lines (`Harpoon Gun`, `Oxygen Tank`, `Swim Flippers`, `Dive Cargo Pack`, `Headlamp`).
5. **Pixel Art & Audio (`src/rendering/sprites.js`, `src/rendering/renderer.js`, `src/rendering/minimap.js`, `src/core/audio.js`)**:
   - Crisp `480 × 270` internal pixel resolution scaled sharply, hand-crafted multi-frame pixel matrices with dark outlines, god rays, headlamp halo, explored fog-of-war radar minimap, and Web Audio retro SFX.

---

## Verification Status

* **Automated tests (`npm test`)**: **Passing** (covers world BFS reachability to Abyssal Vault, 5 relic spawns, dive bag capacity/banking/rescue, base building & workshop-gated gear upgrades, save/load round-trip, diver O2/harpoon/enemy combat, and sprite palette/dimension integrity).
* **Syntax & DOM ID checks**: Verified `node --check` on all `.js`/`.mjs` files and all 24 `getElementById` bindings in `index.html`.
* **Live Browser Visual Check**: Automated browser inspection timed out (`OP_TIMEOUT` from the IDE webview service), so **visual playtesting in your own browser on `http://127.0.0.1:4173`** is recommended first thing at home!

---

## Suggested Next Steps for Version 2 (When Resuming at Home)

To continue working seamlessly on another machine:
```bash
git pull
npm start
```
Then tell Antigravity: *"Đọc AGENTS.md và HANDOFF.md rồi làm tiếp..."*

Good Version 2 directions to explore next:
1. **Playtest & Tune Feel**: Adjust swim speed, O2 drain curve, shark windup timing, and material drop rates after playing 2–3 dives.
2. **Deeper Base Customization & Visual Life**:
   - Add NPC helper / boat / submarine dock on the surface, day/night cycle with warm glowing cabin lanterns, or free-placeable decorations (torches, trophy stands displaying unlocked Relics!).
3. **More Underwater Variety**:
   - Add a **Spear-Net / Grappling Hook** or **Harpoon Gun Modes** (Rapid Bolt vs Heavy Piercing), **Underwater Submarine / Mini-Pod** for deep transport, and additional biomes (Volcanic Hydrothermal Rift, Sunken Temple with puzzle gates).
4. **Audio Polish**: Add gentle procedural ambient ocean chiptune music toggle alongside the retro SFX.
