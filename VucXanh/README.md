# VỰC XANH — Playable First-Person Survival & Base-Building Game (`VucXanh/`)

Game Godot `4.7.2.stable.official` góc nhìn thứ nhất. Sinh tồn trên đảo, lặn tìm vật liệu quý và xây căn cứ. Nhánh hiện tại là `feat/vucxanh-visual-playtest`. Dự án nằm tại `VucXanh/`, độc lập với `game3d/` và bản thử Abyss Haven ở thư mục gốc.

## Chơi trên trình duyệt

Mở bản chơi thử trên máy tính bằng tài khoản ChatGPT có quyền truy cập. [Chơi Vực Xanh](https://vuc-xanh-playtest.kh-ng-gian-l-1577.chatgpt.site/)

## Dựng bản web từ mã nguồn

Cần Node.js 20 trở lên, Godot `4.7.2.stable.official.ed1daf0bf` và export templates cùng phiên bản. Mẫu dùng để dựng là `web_nothreads_release.zip`. Từ thư mục gốc của repo, chạy:

```sh
node VucXanh/tools/export-web.mjs
python3 -m http.server 3000 --directory VucXanh/build/web
```

Script mặc định tìm `godot` trong `PATH`, hoặc đọc biến `GODOT_BIN`. Có thể truyền thư mục đầu ra mới và đường dẫn Godot làm hai tham số. Ví dụ trên Windows dùng `node VucXanh/tools/export-web.mjs VucXanh/build/web "C:/Godot/Godot_console.exe"`. Mở `http://localhost:3000/` hoặc dùng cổng preview của môi trường cloud. Script chuẩn bị một bản sao tạm với Compatibility/WebGL 2, xuất Web không luồng, nén WebAssembly và kèm các thông báo bản quyền. Bản chạy trực tiếp từ dự án dùng Forward Plus.

Khi cập nhật link chơi thử, đóng gói đầu ra của script thành thư mục tĩnh `dist/` của Site hiện có. Site riêng `vuc-xanh-playtest` có project ID `appgprj_6b10c9f40eb481919886e54cd377b277`. Dùng Sites để lấy quyền ghi mới và cập nhật đúng Site. Tệp `.wasm-gzip.bin` là dữ liệu nén mà loader tự giải nén, nên máy chủ phục vụ tệp này như tệp nhị phân thông thường. Save web nằm trong dữ liệu của trình duyệt theo địa chỉ của Site.

## Chơi trên Windows

- Giải nén bản ZIP chơi thử và mở **`VucXanh.exe`**. [Tải bản Windows](https://drive.google.com/file/d/1OIe7OJqDkG_9k0fvmuRXz0k3EqiEDuGW/view?usp=drivesdk)
- Chạy từ mã nguồn: nhấp đúp **`CHOI_VUC_XANH.bat`** trong thư mục này hoặc chạy `godot --path VucXanh` từ thư mục gốc. Dự án dùng Godot 4.7.2.
- Saves persist cleanly under `user://vuc_xanh_v2_save.json` (with `.bak.json` backup), supporting both **Continue (`Tiếp tục`)** and **New Game (`Chơi mới`)**.
- Automated tests isolate saves under `user://tests/<run_id>/` via `SaveManager.configure_test_run()` and never mutate or delete player saves; corrupt primary saves recover cleanly from `.bak.json` without erasing or overwriting corrupt files.

## Play Guide & Progression Loop
1. **Controls:**
   - `W A S D`: Walk on island/house/pier; 3D swim toward look direction underwater
   - `Mouse`: Free first-person look (`Esc` pauses / releases cursor)
   - `Shift`: Sprint / Fast swim · `Space` / `Ctrl`: Jump or ascend / descend
   - `E`: Pick up items, drink at NW Freshwater Spring, open Chest/Campfire/Workbench, collect Water Collector, pump O₂ at Air Pump, cut Wreck Hatch, or repair Hilltop Signal Tower
   - `1`: Tay không · `2` / `F`: Đèn lặn · `3`: Ăn nhanh · `4`: Uống nhanh · `5`: Máy cắt · `6` / `B`: Xây dựng
   - Trong chế độ xây: lăn chuột đổi mẫu, `R` xoay, chuột trái đặt, chuột phải hoặc `Esc` hủy. Khi đứng ngoài chế độ xây, nhìn vào công trình rồi bấm `V` để di dời hoặc `X` để tháo.
   - `Tab` / `I`: Bag, Chest Transfers & Recipe Crafting · `F5`: Quick Save
2. **Recommended Progression:**
   - **Starter Camp:** Gather driftwood, stone, plant fiber, and coconuts on the sandy beach (plus fresh water at the NW **Suối nước ngọt**). Press `[B]` to build a walkable **Foundation, Floor, Walls, Passable Doorway, Roof, and Stairs**, plus **Chest**, **Campfire**, and **Rainwater Collector**.
   - **Shallow Salvage (Lagoon Rescue Boat ~4.4m):** Swim down the pier into the turquoise lagoon toward the orange **Rescue Boat** to collect `Mô-đun cắt`, `Mảnh đồng`, and `Cao su`.
   - **Home Upgrades:** Build a **Workbench** & **Manual Air Pump** (`Trạm bơm khí tay` refills tank O₂ separately from surfacing breath hold). Craft the **Dive Cutter `[5]`**, **Upgraded O₂ Tank**, **Fins**, **Cargo Pack**, and **High-Output Torch**.
   - **Deep Reef & Shipwreck (~8–10m):** Swim through the coral-framed **Reef Arch** to the **Hero Shipwreck**, cut open the locked steel **Cargo Hatch** using **Dive Cutter `[5]`**, retrieve `Lõi tín hiệu`, and repair the **Signal Tower** on the west ridge (with free exploration and building afterward).

## Verified Route Collision Fixes (`tests/collision_repro_test.gd` & `tests/full_game_suite_test.gd`)
Reproduced and resolved the baseline pass-through and doorway/stair blockers before expansion:
- **`_add_solid_mesh()` boulders & reef pillars (`CoastalBoulder`, `ReefArchPillar`):** Previously spawned `StaticBody3D` without `CollisionShape3D`, allowing walking/swimming through solid stone. Added `create_convex_collision()`.
- **`rock_arch` & `wreck_hull` (`ReefArchCrown_FastSwim`, `ShipwreckHull_FastSwimDiag`):** Previously visual-only `MeshInstance3D`, allowing fast-swim pass-through into crown and starboard hull. Added `create_trimesh_collision()` while preserving open arch tunnel & cutout hold doorway.
- **Veranda / House Stairs (`ShelterStairs_Walk`, `PlacedPiece` stairs):** Discrete step risers snagged capsule feet; paired visual steps with smooth sloped `BoxShape3D` ramp colliders.
- **Shipwreck Cargo Doorway (`ShipwreckDoorway_SwimIn`):** Expanded doorway clearance to `2.9m × 2.3m` and lowered diver swim capsule (`0.32m` radius, `1.52m` height, `safe_margin = 0.015`, `max_slides = 6`).
- **Modular House Pieces & Post-Load / Post-Cut Collision:** Verified player-built `foundation`, `floor`, `wall`, `doorway` (open center gap), `roof`, `stairs`, and stations retain solid/passable collisions immediately, after save/reload, and after cutting open `LockedCargoHatch`.

## Automated Verification Results (Godot 4.7.2)
- `tests/collision_repro_test.gd`: **22/22 PASS** (exits non-zero on any pass-through/blocker defect; verified with `--inject-defect` failure-injection proof -> **15 passed / 2 failed, EXIT_CODE=1**)
- `tests/route_smoke_test.gd`: **10/10 PASS** (tay và công cụ bên phải, hotbar ở giữa, cầu tàu, HUD khi lặn, cửa tàu đắm)
- `tests/full_game_suite_test.gd`: **34/34 PASS** (inventory weight/transfers, cancel/dismantle/relocate safety, station loop, save/reload house + chest + station reuse, locked/opened hatch collisions, and Signal Tower completion)
- `tests/save_isolation_test.gd`: **24/24 PASS** (cách ly save, fallback bản sao lưu, tọa độ và phiên bản sai, bật lại autosave khi chơi mới)
- `tests/windowed_verify_test.gd` (Windowed Forward+ Vulkan GPU `1280×720`, `NVIDIA GeForce GTX 1050 Ti`): **17/17 PASS** (renders valid `1280×720` viewport, real `continue_saved_game()` reload, chest/station reuse, pier swim-to-shore, modular house & wreck hatch collision)
- *Note on Playtime:* Full 2–3 hour human playtest pacing and live manual play session have not yet been executed; all progression, pacing constants (`HUNGER_DRAIN_PER_SEC`, `THIRST_DRAIN_PER_SEC`, `COLLECTOR_BOTTLE_INTERVAL_SECONDS`), and full-loop transitions were verified deterministically via headless & automated windowed GPU runs.

## Xuất bản Windows

Đặt mẫu xuất Windows x86-64 của Godot 4.7.2 trước khi chạy từ thư mục gốc:

```powershell
New-Item -ItemType Directory -Path build -Force
godot --headless --path VucXanh --import
godot --headless --path VucXanh --export-release Windows ../build/VucXanh.exe
```

Khi đóng gói, kèm `LICENSE.txt` và `COPYRIGHT.txt` từ bản Godot tương ứng cùng `assets/fonts/OFL.txt` của Noto Sans.
