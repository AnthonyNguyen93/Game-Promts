# VỰC XANH — Thiết kế game và tài liệu bàn giao cho Anti

**Phiên bản tài liệu:** 1.0  
**Ngày:** 25/11/2026  
**Ngôn ngữ giao diện ưu tiên:** Tiếng Việt  
**Repository:** https://github.com/AnthonyNguyen93/Game-Promts.git  
**Người nhận:** Anti / Antigravity và người phát triển tiếp theo.

> Hãy đọc toàn bộ tài liệu trước khi triển khai. Mục tiêu là một game sinh tồn, khám phá biển và xây căn cứ có chiều sâu. Thời lượng dài phải đến từ nội dung, kỹ năng và khả năng khám phá mới; không đến từ việc tăng lượng nguyên liệu hoặc thời gian chờ một cách máy móc.

## 01. Cách dùng tài liệu và trạng thái quyết định

Đây là tài liệu tổng hợp những gì chủ dự án và Codex đã trao đổi, kèm đề xuất bổ sung để biến ý tưởng thành các bước triển khai có thể kiểm tra. Không phải mọi hệ thống mô tả ở đây đã tồn tại trong mã nguồn.

| Loại thông tin | Cách hiểu |
|---|---|
| Đã thống nhất | Đảo hoang, tìm thức ăn, lặn lấy tài nguyên quý, mang về xây căn cứ; tiến trình dài; hướng mỹ thuật 3D low-poly mềm và UI máy lặn |
| Định hướng thiết kế | Chơi đơn, góc nhìn thứ nhất; sinh tồn ban đầu rồi chuyển trọng tâm sang khám phá; cốt truyện bí ẩn và kết thúc có thể tiếp tục chơi |
| Thông số thử nghiệm | Thời lượng 60–80 giờ, oxy, sức chứa, công thức, tần suất cảnh báo và ngân sách hiệu năng; cần đo và điều chỉnh |
| Đề xuất kỹ thuật chưa chốt | Nền tảng phát hành, engine 3D, renderer, cấu trúc thư mục triển khai mới và định dạng save cuối cùng |
| Nội dung mở rộng | Toàn bộ sáu tầng biển, phương tiện cuối game, thời tiết nâng cao và mục tiêu hoàn thành 100–120 giờ |

**Nhiệm vụ hiện tại của người nhận:** làm một lát cắt chơi được khoảng 2–3 giờ trước; chứng minh vòng lặp hay rồi mới mở rộng. Không diễn giải tài liệu này thành yêu cầu hoàn thành một game 80 giờ trong một lần sửa mã.

Thứ tự đọc: hiện trạng repo → tầm nhìn → vòng chơi → hệ thống và cân bằng → mỹ thuật/UI → dữ liệu → phạm vi prototype → kế hoạch và nghiệm thu.

## 02. Hiện trạng repository và khác biệt cần xử lý

Đã đọc qua GitHub ngày 25/11/2026: `AGENTS.md`, `README.md`, `HANDOFF.md`, `package.json` và cây thư mục trên nhánh `main`.

### 2.1. Những gì tài liệu repo đang mô tả

Repo hiện chứa **Abyss Haven**, một game web 2D pixel-art dùng HTML5 Canvas và JavaScript ES Modules, không có dependency trong `package.json`.

- `index.html`: canvas và các bảng giao diện.
- `server.mjs`: máy chủ HTTP cục bộ.
- `src/main.js`: vòng lặp, input, autosave.
- `src/config/gameData.js`: thông số bản đồ, biome, tài nguyên, trang bị, công trình.
- `src/core/state.js`: trạng thái, tiến trình, chế tạo và serialization.
- `src/world/worldGen.js`: sinh thế giới theo seed.
- `src/entities/`: người lặn, kẻ địch, vật phẩm.
- `src/rendering/`: sprite, renderer, minimap.
- `src/ui/hud.js`: HUD và các menu.
- `tests/gameLogic.test.js`: kiểm tra logic.

Lệnh hiện có trong `package.json`:

```bash
npm start
npm test
```

Theo README, server chạy tại `http://127.0.0.1:4173`. `npm test` gọi `node --test tests/*.test.js`.

`AGENTS.md` hiện yêu cầu render pixel `480 × 270`, giữ game không dependency trừ khi được yêu cầu thay đổi, logic thuần tách DOM, giữ đường bơi tới vùng cuối có thể tiếp cận, và cập nhật `HANDOFF.md` khi kết thúc phiên hoặc trước khi push.

`HANDOFF.md` cũ báo cáo đã có các biome, kho báu, chiến đấu lao, sáu công trình, nâng cấp trang bị và save `localStorage` với khóa `abyss_haven_save_v1`. Đó là **báo cáo có sẵn của phiên trước**, chưa phải kết quả chạy thử mới của tài liệu này.

### 2.2. Định hướng mới khác bản cũ thế nào?

| Hạng mục | Prototype được mô tả trong repo | Mục tiêu VỰC XANH |
|---|---|---|
| Góc nhìn | 2D nhìn ngang | 3D góc nhìn thứ nhất |
| Mỹ thuật | Pixel-art nét đậm | Low-poly mềm, vật liệu đơn giản |
| Sinh tồn | Trọng tâm oxy và chiến đấu | Thêm thức ăn, nước, chuẩn bị chuyến đi |
| Xây dựng | Các ô công trình cố định | Ghép mô-đun và đặt công trình có kiểm tra |
| Tiến trình | Nâng cấp và tiếp cận Vault | Công cụ mở đường, khám phá, nghiên cứu, cốt truyện |
| Kết thúc | Có mini-boss theo tài liệu cũ | Nhiệm vụ tổng hợp kỹ năng lặn; boss lớn không bắt buộc |
| Thất bại | Bản cũ mô tả cứu hộ và giữ khoảng 65% đồ | Thiết kế mới ưu tiên giữ đồ chính, rơi chiến lợi phẩm để lấy lại |

**Không được gọi việc đổi màu Canvas là đã thực hiện mục tiêu 3D.** Đồng thời, không xóa prototype cũ hoặc làm hỏng đường chạy hiện tại chỉ để bắt đầu hướng mới.

Anti cần khảo sát mã thật và ghi quyết định kỹ thuật ở giai đoạn P0. Có thể mở phần triển khai 3D độc lập, chẳng hạn thư mục `game3d/`, và bảo tồn bản 2D như một prototype tham khảo. Tên thư mục này là đề xuất, chưa phải đường dẫn đã tồn tại.

Quy tắc pixel `480 × 270` tiếp tục áp dụng cho bản 2D trong phạm vi cũ. Nó không phải tiêu chuẩn hình ảnh của bản 3D đã chọn trong cuộc trao đổi mới. Khi bắt đầu triển khai 3D, cập nhật hướng dẫn theo đúng phạm vi để không còn hai yêu cầu mâu thuẫn cùng áp dụng một renderer.

Tài liệu này không yêu cầu viết lại engine, tự xây WebGL renderer hoặc đổi công nghệ bằng mọi giá. Có thể tái sử dụng ý tưởng và kiểm thử logic, nhưng phải kiểm tra giả định trước khi chuyển mã sang một thế giới 3D.

## 03. Tóm tắt game

**Tên làm việc:** VỰC XANH.

**Thể loại:** Sinh tồn, khám phá dưới biển, thu thập, chế tạo và xây căn cứ.

**Trải nghiệm cốt lõi:** Trên đảo, người chơi xây cuộc sống. Dưới biển, người chơi đánh đổi sự an toàn để làm cuộc sống đó tốt hơn.

Người chơi tỉnh dậy trên một đảo sau vụ đắm tàu. Đảo có đủ tài nguyên để sống qua ngày. Những thứ giúp có điện, công cụ tốt, phương tiện và câu trả lời về quần đảo nằm dưới biển: trong rạn san hô, tàu đắm, hang ngầm, trạm nghiên cứu và một công trình dưới vực sâu.

Một tín hiệu vô tuyến dẫn người chơi tìm nguyên nhân tàu thuyền mất tích. Căn cứ phát triển từ mái che và đống lửa thành nơi có xưởng, điện, vườn, cầu tàu và phòng nghiên cứu. Cuối cùng, người chơi chuẩn bị chuyến lặn quan trọng để phục hồi hệ thống phát tín hiệu và giải quyết bí ẩn.

### 3.1. Những cảm giác phải đạt

1. **An tâm khi về nhà:** căn cứ là nơi nghỉ, cất đồ và nhìn thấy thành quả.
2. **Tò mò khi nhìn xuống biển:** có bóng vật thể, tín hiệu hoặc lối đi khiến người chơi muốn khám phá.
3. **Căng thẳng có thể hiểu:** biết mình đang thiếu khí, đi xa hay mang quá nhiều.
4. **Tiếc nhưng muốn thử lại:** thất bại gây thiệt hại vừa phải và cho một mục tiêu phục hồi rõ ràng.
5. **Tiến bộ thấy được:** trang bị mới thay đổi khả năng, căn cứ thay đổi hình dáng và công dụng.

### 3.2. Đối tượng và nhịp chơi

Hướng tới người thích khám phá, xây căn cứ và tiến trình đều, có thể chơi theo phiên 30–60 phút. Không yêu cầu phản xạ chiến đấu liên tục. Chơi đơn là phạm vi đầu tiên; multiplayer không thuộc prototype.

Mục tiêu bản đầy đủ: 60–80 giờ cốt truyện ở lần đầu, 100–120 giờ nếu khám phá và xây dựng sâu. Đây là giả thuyết thiết kế, không phải cam kết thời lượng hoặc bằng chứng game đã cân bằng.

## 04. Trụ cột thiết kế

- **Biển là nguồn tiến triển chính.** Đảo đủ sống; công nghệ và phát hiện quan trọng cần lặn.
- **Tự chọn mức rủi ro.** Người chơi quyết định đi xa hơn, lấy thêm đồ hay quay về.
- **Nâng cấp mở cách chơi.** Đèn, máy cắt, dây dẫn đường và phương tiện tạo khả năng mới.
- **Xây dựng giải quyết vấn đề.** Mỗi công trình chức năng giúp chuẩn bị hoặc khám phá tốt hơn.
- **Tiến trình dài nhờ nội dung.** Vùng mới đem lại bài toán mới, không chỉ thêm máu địch hoặc tăng giá đồ.
- **Tôn trọng thời gian.** Công nghệ phải giảm việc lặp cũ; không bắt người chơi canh game ngoài đời.
- **Thế giới dễ đọc.** Hình ảnh, âm thanh và UI giúp nhận biết nguy hiểm trước khi chịu hậu quả.

## 05. Vòng chơi và một chuyến lặn mẫu

```text
Chuẩn bị tại căn cứ
  → Chọn mục tiêu và trang bị
  → Đến điểm lặn
  → Khảo sát / thu thập / mở đường
  → Đánh giá khí, đường về và sức chứa
  → Quay về, chuyển đồ vào kho
  → Chế tạo / nghiên cứu / xây dựng
  → Có khả năng tiếp cận mục tiêu tiếp theo
```

Một chuyến phải tạo ít nhất một giá trị: tài nguyên hữu ích, hiểu biết mới hoặc mở lối đi. Khám phá bí mật và đánh dấu điểm quay lại cũng được ghi nhận là tiến triển.

**Ví dụ:** người chơi thấy máy phát điện cũ gần cuối thời gian khí. Máy nặng, gần đầy túi; một khoang hàng khác ở gần đó chưa mở. Họ có thể lấy máy rồi về, bỏ vật liệu ít giá trị để lấy thêm, hoặc đánh dấu khoang cho chuyến sau. UI cung cấp thông tin để quyết định; không tự ép họ ở lại.

Không tự gửi đồ về kho ngay khi đầu người chơi chạm mặt nước ở một vị trí bất kỳ. Hành trình vận chuyển chỉ hoàn tất khi đến kho, tàu hoặc điểm tiếp nhận hợp lệ. Nếu giữ cơ chế auto-bank của bản 2D để thử nghiệm, phải ghi rõ đó là khác biệt tạm thời.

## 06. Điều khiển và cảm giác vận động

Đây là mapping đề xuất cho bản 3D PC; bản 2D cũ vẫn có mapping riêng.

| Thao tác | Phím đề xuất |
|---|---|
| Đi / bơi | WASD |
| Nhìn / ngắm | Chuột |
| Tương tác / nhặt | E |
| Dùng công cụ | Chuột trái |
| Chức năng phụ / ngắm | Chuột phải, tùy công cụ |
| Chạy / bơi nhanh | Shift |
| Nhảy trên cạn / bơi lên | Space |
| Bơi xuống | Ctrl |
| Túi đồ | Tab |
| Xây dựng | B |
| Nhật ký / mục tiêu | J |
| Bản đồ khảo sát | M |
| Chọn công cụ | 1–6 hoặc con lăn |
| Tạm dừng | Esc |

- Đi, xuống nước và lên bờ phải liên tục, không mắc ở mép bến.
- Bơi nhanh hữu ích nhưng tiêu hao thể lực và khí nhiều hơn; thả Shift trở lại trạng thái thường ngay.
- Hạn chế rung camera và hiệu ứng nghiêng đầu; có thể tắt để giảm say chuyển động.
- Tương tác bằng hướng nhìn, có tên đối tượng và khoảng cách hợp lệ.
- Mở menu hoặc tạm dừng phải xử lý input chuột đúng; đóng menu không bắn nhầm công cụ.
- Giai đoạn prototype có thể dùng va chạm và lực nổi đơn giản, miễn cảm giác dễ đoán.

## 07. Sinh tồn: khó lúc đầu, ổn định dần về sau

### 7.1. Chỉ số

| Chỉ số | Vai trò | Quy tắc |
|---|---|---|
| Máu | Chấn thương và nguy hiểm trực tiếp | Hồi phục qua nghỉ, thức ăn hoặc vật tư phù hợp |
| Đói | Khuyến khích chuẩn bị thức ăn | Có cảnh báo trước, không tụt quá nhanh |
| Khát | Khuyến khích xây nguồn nước | Có nước ban đầu và giải pháp ổn định |
| Khí thở | Ngân sách chuyến lặn | Chỉ tiêu hao theo tình huống lặn và hoạt động |
| Thể lực | Bơi nhanh, vận động mạnh | Hồi tương đối nhanh; không thêm một vòng farm riêng |

Không thêm thanh ngủ, vệ sinh, tinh thần hoặc nhiệt độ liên tục vào prototype. Ảnh concept có thể minh họa nhiệt độ, nhưng không có nghĩa đã chốt một chỉ số sinh tồn mới. Vùng nóng/lạnh về sau có thể là điều kiện trang bị theo khu vực.

### 7.2. Đường phát triển

- 0–2 giờ: tìm dừa, trái cây, cua, cá nhỏ; nhóm lửa, tạo nước uống an toàn.
- 5–8 giờ trong bản đầy đủ: có nguồn nước và thực phẩm ổn định nếu người chơi đầu tư.
- Giữa game: ăn uống là chuẩn bị chuyến đi, chiếm ít thời gian hơn khám phá.

**Thông số khởi điểm để thử:** thanh đói đầy duy trì khoảng 45 phút hoạt động thường; khát khoảng 30 phút. Bữa ăn phổ thông phục hồi một phần đáng kể, đủ cho hơn một chuyến gần. Khi hết đói/khát, có giai đoạn cảnh báo và suy giảm từ từ; không chết tức thì.

Các con số dùng thời gian mô phỏng đang chạy, không dùng thời gian thực khi game đóng. Tạm dừng single-player phải dừng tiêu hao chỉ số.

### 7.3. Thức ăn

| Loại | Lợi ích |
|---|---|
| Trái cây, dừa | Giải pháp đầu game; sản lượng giới hạn nhưng có thể tái sinh |
| Cá hoặc cua nướng | Rẻ, hợp chuyến gần |
| Đồ hun khói | Để lâu, thích hợp đi xa |
| Bữa ăn đầy đủ | Tăng nhẹ thể lực hoặc sức chịu đựng tạm thời |
| Món chuyên dụng | Hỗ trợ nhiệm vụ cụ thể; không thay thế đồ lặn bắt buộc |

Thức ăn chỉ hỏng theo thời gian chơi. Không cộng buff vô hạn hoặc cho phép ăn liên tục để bỏ qua toàn bộ nguy hiểm. Không cần hệ mô phỏng dinh dưỡng phức tạp.

## 08. Biển, bản đồ và khám phá

### 8.1. Sáu vùng mục tiêu của bản đầy đủ

| Vùng | Độ sâu quy ước | Bài toán chính | Phần thưởng |
|---|---:|---|---|
| Đầm phá | 0–10 m | Học bơi, bắt cá, nhặt đồ | Thực phẩm, gỗ trôi, phế liệu |
| Rạn ngoài | 10–25 m | Dòng chảy nhẹ, lãnh thổ sinh vật | Đồng, cao su, linh kiện |
| Nghĩa địa tàu | 25–50 m | Khoang kín, cắt cửa, vận chuyển | Hợp kim, máy móc, bản thiết kế |
| Hang ngầm | 40–80 m | Tối, giao lộ, tìm lối về | Khoáng chất, mẫu nghiên cứu |
| Vùng núi lửa | 80–140 m | Nhiệt, khí độc, chọn tuyến | Vật liệu chịu nhiệt, nguồn năng lượng |
| Vực sâu | 140–220 m | Thiết bị chuyên dụng, hành trình cuối | Công nghệ và bí mật cốt truyện |

Độ sâu là quy ước gameplay. Những vùng có khoảng sâu chồng lên nhau được phân biệt bằng địa hình và lối vào. Không trình bày đây là mô phỏng lặn ngoài đời.

Mỗi vùng gồm vành ngoài an toàn hơn, khu khai thác để quay lại và địa điểm đặc biệt có phần thưởng độc nhất. Mở vùng mới phải có chỗ để học cơ chế trước khi vào nơi nguy hiểm nhất.

### 8.2. Địa điểm có nội dung

Một điểm đáng nhớ cần có: hình dáng nhận biết, lý do đến, một bài toán, phần thưởng và dấu vết câu chuyện. Ví dụ: tàu nghiêng có cửa khóa, đường vào qua khoang vỡ, máy móc có thể tháo và nhật ký chỉ tới trạm nghiên cứu.

Không tạo quá nhiều điểm sao chép chỉ đổi màu. Trong bản đầy đủ có thể đặt mục tiêu sơ bộ 3–5 địa điểm chính và vài điểm nhỏ mỗi vùng, nhưng phải kiểm tra khối lượng sản xuất trước khi cam kết.

### 8.3. Quy tắc bản đồ

- Đặt thủ công các lối đi và điểm cốt truyện quan trọng; có thể ngẫu nhiên hóa đồ phụ.
- Nếu dùng procedural generation, seed và phiên bản generator phải ổn định; kiểm tra đường tiếp cận.
- Đường tới mục tiêu bắt buộc không phụ thuộc vào một khe ngẫu nhiên có thể bị bít.
- Cho đặt mốc: khoang chưa mở, tài nguyên nặng, nguy hiểm, cửa hang và điểm khí.
- Sương và bóng tối tạo không khí nhưng phải giữ đường đi, vật tương tác và dấu hiệu nguy hiểm đọc được.
- Không khóa tuyến bắt buộc sau một lịch thủy triều dài hoặc sự kiện hiếm ngoài kiểm soát.
- Tài nguyên thiết yếu có nguồn hồi hoặc nguồn dự phòng; đồ độc nhất có cơ chế phục hồi.

## 09. Khí thở, độ sâu và quyết định quay về

### 9.1. Ba trục nâng cấp riêng

1. **Khí:** ở dưới nước được lâu hơn.
2. **Khả năng chịu sâu / môi trường:** đi vào điều kiện mới.
3. **Di chuyển và tải:** tiếp cận xa, mang chiến lợi phẩm thuận tiện hơn.

Bình lớn không tự mở mọi tầng sâu. Chuông khí không thay thế bộ đồ chịu sâu. Phương tiện chở hàng không tự đi lọt mọi hang.

| Giai đoạn | Khí ở hoạt động thường | Khối lượng mang |
|---|---:|---:|
| Đầu game | Khoảng 6 phút | 20 kg |
| Đầu giữa | Khoảng 9 phút | 28 kg |
| Giữa game | Khoảng 12 phút | 36 kg |
| Cuối game | Khoảng 15 phút | 45 kg, thêm phương tiện |

Các mốc trên là cấu hình thử. Thời gian khí không tính thời gian đi bằng tàu hoặc xử lý đồ tại căn cứ.

### 9.2. Công thức minh bạch để cân bằng

```text
air_used = base_air_per_second × activity_factor × equipment_factor × simulation_dt
```

Khởi điểm: vận động thường có hệ số 1, bơi nhanh khoảng 1.3. Không tự động tăng cực mạnh tiêu hao theo độ sâu rồi lại áp thêm cổng trang bị mà không kiểm tra tác động chồng nhau.

Điều kiện độ sâu nên cảnh báo trước, có dấu hiệu trên thiết bị, và cho cơ hội quay lên. Không giết tức thì chỉ vì vượt một ranh giới vô hình.

### 9.3. Cảnh báo quay về

Ước tính dựa trên tuyến về đã biết và tốc độ bơi bảo thủ, cộng ít nhất khoảng 30% dự phòng ban đầu. Trong hang phải tính đường đã đi, không dùng khoảng cách đường thẳng xuyên qua đá. Nếu chưa có đường đáng tin, hiển thị mức ước tính và cảnh báo bảo thủ.

Khi khí dự kiến còn lại gần bằng khí cần về, hiện hướng và nhắc quay lại. Cảnh báo khẩn cấp dùng số, biểu tượng và âm thanh; tránh nhấp nháy liên tục. Không chỉ dựa vào ngưỡng 20% cố định.

Hết khí: mất máu theo thời gian đủ để người chơi hiểu nguyên nhân và có cơ hội xử lý ngắn. Việc mở menu không làm khí âm, nhảy thời gian hay tạo lần trừ lặp.

## 10. Trang bị, chế tạo và mở công nghệ

| Trang bị | Khả năng mới |
|---|---|
| Mặt nạ, chân vịt | Khảo sát vùng nông tốt hơn |
| Bình khí đầu tiên | Chuyến khám phá thực sự |
| Đèn | Đọc đường trong khoang tối |
| Dao cắt | Tháo lưới, dây, vật cản mềm |
| Máy cắt | Mở cửa kim loại, lấy thiết bị |
| Dây dẫn đường | Đi hang phức tạp và lần lại tuyến |
| Bộ đồ lặn sâu | Tiếp cận điều kiện độ sâu mới |
| Thiết bị đẩy | Đi xa và vận chuyển hiệu quả |
| Máy quét | Tìm tín hiệu và cấu trúc bị che |
| Tàu lặn nhỏ | Căn cứ di động ở phần cuối |

Ưu tiên ít cấp có thay đổi rõ. Không làm mười cấp bình chỉ khác nhau vài phần trăm. Công thức mở theo khám phá, bản thiết kế và khả năng xưởng; vật liệu đủ nhưng chưa hiểu công nghệ thì chưa chế tạo được.

### 10.1. Tránh kẹt ngay đầu game

- Bình khí đầu tiên là đồ cứu hộ tìm được gần bờ, hoặc sửa được bằng vật liệu trên bờ; không yêu cầu tài nguyên chỉ có dưới sâu.
- Bơm nạp khí ban đầu dùng tay, không phụ thuộc máy phát điện nằm sau cửa cần máy cắt.
- Cơ sở chế tạo ban đầu hoạt động bằng tay.
- Thiết bị nghiên cứu đầu có thể phân tích cơ bản bằng tay; nghiên cứu cao cấp mới cần điện.
- Vật tư sửa công cụ thiết yếu có nguồn ở vùng an toàn.

### 10.2. Công thức mẫu cho prototype

Mỗi số lượng dưới đây là đơn vị vật phẩm; khối lượng của từng đơn vị nằm trong dữ liệu riêng.

| Công thức | Nguyên liệu thử | Điều kiện / công dụng |
|---|---|---|
| Mái che | 8 gỗ, 6 sợi | Điểm nghỉ, hồi sinh |
| Bếp | 6 đá, 4 gỗ | Nấu đồ ăn |
| Bồn hứng nước | 6 gỗ, 4 sợi, 2 vải | Ổn định nguồn nước |
| Rương | 8 gỗ, 2 sợi | Cất đồ |
| Bàn chế tạo | 8 gỗ, 4 sợi, 2 phế liệu | Chế tạo và sửa cơ bản |
| Trạm nạp khí tay | 6 phế liệu, 4 gỗ, 2 cao su | Nạp bình; cao su có trong đồ trôi vùng nông |
| Bàn nghiên cứu | 4 gỗ, 4 phế liệu, 1 linh kiện | Phân tích mẫu và bản thiết kế đơn giản |
| Máy cắt | 6 phế liệu, 4 đồng, 1 mô-đun cắt | Mô-đun được bảo đảm có ở địa điểm tiếp cận bằng đồ đầu |
| Đèn lặn | 2 phế liệu, 1 kính, 1 bộ pin | Kính và pin thu hồi từ tàu nhỏ chưa bị khóa |

Mô-đun cắt không được nằm sau chính cánh cửa cần máy cắt. Máy phát điện mục tiêu của prototype được đặt sau cửa đó để chứng minh vòng lặp mở đường.

Mục tiêu cho phần lớn món bắt buộc: đủ nguyên liệu qua khoảng 2–4 chuyến có mục tiêu khác nhau. Nếu một tuyến phải lặp hơn ba lần chỉ để đủ một món, cần xem lại lượng rơi, nguồn cung hoặc giá công thức.

Không trừ vật liệu nếu thao tác thất bại, hủy đặt công trình hoặc túi đầu ra không đủ chỗ. Chế tạo thành công phải trừ đầu vào và tạo đầu ra như một thao tác thống nhất.

## 11. Tài nguyên, vận chuyển và nền kinh tế

| Nhóm | Ví dụ | Vai trò |
|---|---|---|
| Sinh tồn | Cá, trái cây, gỗ, sợi | Sống và chuẩn bị |
| Xây dựng | Đá, phế liệu, kính | Căn cứ và công cụ phổ thông |
| Công nghệ | Đồng, hợp kim, linh kiện | Trang bị và máy móc |
| Khám phá | Bản thiết kế, mô-đun, mẫu | Mở tiến trình và câu chuyện |

- Không cần tiền, cửa hàng hoặc giao thương trong prototype; kinh tế chính là vật tư, thời gian và rủi ro.
- Nguồn tài nguyên quan trọng phải được gợi ý qua nhật ký, dấu hiệu môi trường hoặc máy quét.
- Vật phẩm nhiệm vụ bảo đảm có, không đặt vào tỉ lệ rơi thấp.
- Không cho đổi vô hạn vật liệu vùng nông thành công nghệ cuối game để bỏ toàn bộ khám phá.
- Dùng giới hạn khối lượng làm giới hạn chính; vật phẩm có thể gộp chồng. Không thêm nhiều hạn mức khó hiểu cùng lúc.
- Tài nguyên nặng đáng giá hơn khi có tàu; nâng cấp vận chuyển phải giảm việc bơi đi bơi lại.
- Cất, lấy, chia chồng, bỏ đồ và di chuyển giữa kho phải giữ đúng tổng lượng.
- Độ bền công cụ không tụt nhanh đến mức phải sửa sau mọi chuyến; dự kiến dùng được nhiều chuyến thường trước khi cần sửa.
- Nạp khí bình thường phải đủ rẻ để thất bại không khóa người chơi khỏi lặn tiếp.

Các bẫy cần kiểm tra: tải lại save để nhân rương, nhận lại đồ nhiệm vụ nhiều lần, tháo công trình nhận nhiều hơn giá xây, chết để dịch chuyển hàng về kho, đổi seed để farm vô hạn hoặc đưa cùng vật phẩm vào hai kho.

## 12. Xây căn cứ và tự động hóa

| Công trình | Vấn đề giải quyết |
|---|---|
| Mái che | Điểm nghỉ và hồi sinh |
| Bếp | Thực phẩm tốt hơn |
| Bồn nước | Giảm thời gian tìm nước |
| Kho | Tổ chức vật tư |
| Xưởng | Chế tạo, sửa chữa |
| Trạm khí | Chuẩn bị lặn |
| Bàn / phòng nghiên cứu | Mở công nghệ |
| Vườn | Nguồn thực phẩm ổn định |
| Hệ điện | Vận hành máy móc cao cấp |
| Cầu tàu | Quản lý phương tiện |
| Trạm tiền tiêu | Rút ngắn hành trình tới vùng xa |

### 12.1. Quy tắc xây dựng

- Cho ghép sàn, cột, tường, mái; công trình chức năng đặt trên nền hợp lệ.
- Preview hiển thị vị trí và hướng trước khi xác nhận.
- Kiểm tra nền, điểm tựa, va chạm, khoảng cách và nguyên liệu.
- Vị trí hợp lệ và không hợp lệ có biểu tượng/chữ, không chỉ màu.
- Xây và tháo có thời gian ngắn; không mô phỏng kết cấu sập phức tạp ở prototype.
- Có cách di chuyển đồ đặt nhầm với chi phí thấp; nội dung rương phải được bảo toàn hoặc yêu cầu lấy ra rõ ràng.
- Căn cứ nhỏ gọn vẫn đủ hoàn thành game. Trang trí và nhà lớn là lựa chọn.

### 12.2. Điện và tiện nghi

Đầu game vận hành thủ công; giữa game dùng máy phát hoặc nguồn điện đơn giản; cuối game tối ưu nguồn điện và phương tiện. Mô phỏng điện ban đầu chỉ cần công suất cung cấp, nhu cầu và trạng thái thiết bị. Tránh mạng dây vật lý phức tạp.

Mất điện làm dừng thiết bị cần điện, không xóa nghiên cứu hoặc phá kho. Nước và thức ăn luôn có phương án thủ công dự phòng.

Không cho quái phá nhà trong lúc người chơi lặn. Bão nâng cao có thể làm hỏng nhẹ bộ phận ngoài trời, phải có dự báo và cách gia cố. Không có thiệt hại khi game đóng.

## 13. Sinh vật, nguy hiểm và chiến đấu

Nguy hiểm chính đến từ khí, khoảng cách, định hướng, địa hình và chuẩn bị. Sinh vật góp phần làm biển sống động; không biến mọi chuyến thành chuỗi đánh nhau.

Sinh vật nguy hiểm có vùng lãnh thổ và hành vi: tuần tra → phát hiện → cảnh báo → tiếp cận/tấn công → rút hoặc mất dấu. Đòn mạnh cần báo trước bằng chuyển động hoặc âm thanh. Có cách né, dùng vật cản hoặc mồi nhử.

- Cá nhỏ tạo sự sống và nguồn thức ăn.
- Sinh vật phòng vệ cục bộ dạy quan sát khoảng cách.
- Kẻ săn mồi tạo áp lực ở một số tuyến.
- Sinh vật lớn hiếm tạo sự kiện đáng nhớ; không liên tục đuổi toàn bản đồ.

Dao, lao hoặc dụng cụ phòng thân có tác dụng rõ, nhưng tránh nguy hiểm thường rẻ hơn đánh. Không bắt giết mọi loài để chế đồ cốt truyện. Prototype chỉ cần một sinh vật nguy hiểm hoạt động tốt.

## 14. Thất bại, phục hồi và độ khó

### 14.1. Chế độ thường đề xuất

- Hồi sinh ở căn cứ hoặc điểm an toàn đã kích hoạt.
- Giữ trang bị chính, nghiên cứu và vật phẩm nhiệm vụ quan trọng.
- Chiến lợi phẩm chưa cất rơi thành túi có ID và đánh dấu vị trí.
- Trang bị hư một phần, sửa bằng vật liệu phổ thông.
- Có bộ đồ cơ bản và đường kiếm vật tư an toàn để phục hồi.

Túi thất bại phải được lưu qua save/load. Chết lần sau không âm thầm xóa túi trước. Nếu cần giới hạn số túi, phải chuyển đồ cũ sang cơ chế phục hồi an toàn hoặc thông báo rõ trước khi áp dụng.

Túi không được rơi trong đá, ngoài bản đồ hoặc sau một cổng mà người chơi mất khả năng vượt. Có phương án cứu hộ tốn chi phí hợp lý khi vị trí không thể tiếp cận; bảo đảm không thu được lợi từ chết có chủ đích.

### 14.2. Các mức khó về sau

Chế độ thư giãn có thể giảm tốc độ đói/khát, tăng dự phòng khí và nhẹ hậu quả chết. Chế độ khó tăng yêu cầu chuẩn bị hoặc giảm thông tin hỗ trợ. Không cần permadeath ở bản đầu.

Độ khó phải chỉnh bằng nhiều yếu tố, không chỉ tăng máu địch và giảm lượng tài nguyên.

## 15. Tiến trình 60–80 giờ của bản đầy đủ

| Mốc mục tiêu | Nội dung | Thành quả |
|---|---|---|
| 0–3 giờ | Sinh tồn đầu, căn cứ sơ khai, đầm phá | Mái che, nguồn ăn ban đầu, bình đầu |
| 3–10 giờ | Rạn ngoài, tàu nhỏ, ổn định nguồn sống | Xưởng, nước ổn định, bè |
| 10–22 giờ | Đảo khác, nghĩa địa tàu | Điện, máy cắt, tàu máy nhỏ |
| 22–38 giờ | Hang ngầm, trạm tiền tiêu | Lặn sâu, nghiên cứu, định hướng hang |
| 38–58 giờ | Vùng núi lửa, phục hồi công nghệ | Vật liệu cao cấp, tàu lặn |
| 58–80 giờ | Vực sâu, chuỗi nhiệm vụ cuối | Giải quyết bí ẩn và kết thúc |

Đây là ngân sách trải nghiệm. Mỗi giai đoạn cần có địa điểm và bài toán riêng đủ tốt để lấp thời lượng. Người chơi giỏi có thể đi nhanh hơn; không chèn khóa thời gian để buộc đạt số giờ.

Mỗi giai đoạn cần ít nhất một cơ chế mới, nâng cấp căn cứ dễ thấy và một mục tiêu lớn tiếp theo. Sau khi có máy cắt, các cửa từng gặp trở thành lý do quay lại. Sau khi có phương tiện, đường cũ thuận tiện hơn và tầm hoạt động mở rộng.

Nội dung phụ: sưu tập cổ vật, nhật ký sinh vật, khảo sát, tìm công trình phụ và xây căn cứ đẹp. Không bắt hoàn thành toàn bộ bộ sưu tập để xem kết thúc chính.

## 16. Cốt truyện, nhiệm vụ và kết thúc

Câu chuyện qua bản ghi, môi trường, tín hiệu và vật thể; hạn chế đoạn hội thoại dài cắt gameplay. Nhật ký luôn cho biết mục tiêu hiện tại, điều đã biết và gợi ý vùng cần đến, nhưng không tự tiết lộ mọi bí mật.

Nhiệm vụ chính mẫu:

1. Sống qua ngày đầu và sửa bộ lặn.
2. Nhặt thiết bị vô tuyến, bắt tín hiệu lạ.
3. Tìm trạm nghiên cứu cũ và hiểu nguy hiểm vùng sâu.
4. Phục hồi công nghệ qua các địa điểm liên quan.
5. Hoàn thiện phương tiện và chuẩn bị chuyến cuối.
6. Vào công trình dưới vực, xử lý sự cố và kích hoạt hệ thống phát tín hiệu.

Đoạn cuối kiểm tra quản lý khí, tìm đường, dùng công cụ và chuẩn bị; không đột ngột yêu cầu một kỹ năng chiến đấu chưa được dạy. Boss lớn không phải điều kiện mặc định.

Người chơi chọn được cứu hoặc ở lại. Kết thúc mở chế độ tiếp tục chơi hoặc tải trạng thái hậu truyện được thiết kế rõ để căn cứ và đồ sưu tập vẫn có giá trị. Không xóa thế giới sau đoạn kết.

## 17. Phong cách hình ảnh đã chọn

**3D low-poly mềm, màu nhiệt đới dịu, đảo ấm và biển sâu bí ẩn.** Giữ góc nhìn thứ nhất. Hình ảnh thân thiện với người lớn, có cảm giác phiêu lưu; không cần hướng hoạt hình trẻ nhỏ hoặc kinh dị liên tục.

### 17.1. Ngôn ngữ tạo hình

- Mô hình có silhouette rõ, mảng lớn và ít chi tiết bề mặt nhỏ.
- Đá có vài mặt lớn; cây có tán dễ phân biệt; cá nhận biết bằng dáng bơi và hình thân.
- Dùng smooth shading ở nơi cần mềm, giữ cạnh rõ ở đá và đồ máy; không buộc mọi vật đều phẳng góc cạnh.
- Chất liệu chủ yếu màu phẳng hoặc texture đơn giản. Đồ gần camera như tay, dụng cụ và bàn chế tạo được ưu tiên chi tiết.
- Đẹp bằng bố cục, tương phản sáng/tối, màu sắc và chuyển động chọn lọc.
- Tránh quá nhiều neon, vật liệu bóng, vết xước chi chít hoặc chi tiết khiến đồ vật lẫn vào nền.

### 17.2. Bảng màu

| Màu | Hex | Vai trò |
|---|---|---|
| Kem cát | `#EADFC8` | Bờ biển, nền menu |
| Xanh ngọc | `#3A9E9A` | Biển nông, trạng thái bình thường |
| Xanh biển đậm | `#102C3A` | Biển sâu, bảng giao diện |
| Xanh lá dịu | `#69866B` | Cây, vật liệu tự nhiên |
| Cam san hô | `#D98969` | Điểm nhấn và lựa chọn |
| Trắng ngà | `#F5F1E7` | Chữ, biểu tượng |

Đây là bảng màu chủ đạo, không giới hạn toàn bộ game chỉ sáu màu. Cảnh báo dùng màu có độ tương phản phù hợp kèm chữ và biểu tượng. Không dùng cam trang trí và cảnh báo quan trọng theo cách không thể phân biệt.

### 17.3. Cảnh vật theo chiều sâu

| Môi trường | Hướng hình ảnh |
|---|---|
| Đảo | Cát kem, nắng vàng, cây dịu, đá xám ấm |
| Căn cứ | Gỗ sáng, vải bạt, dây thừng, kim loại sơn cũ |
| Biển nông | Nước xanh ngọc, màu san hô chọn lọc, nhiều ánh sáng |
| Tàu đắm | Khối tàu nhận ra từ xa, cửa và đường vào dễ đọc |
| Hang | Tương phản có kiểm soát, mốc tự nhiên và dấu dẫn đường |
| Vực sâu | Khối lớn, khoảng trống, xanh đậm và ánh sáng sinh học thưa |

Vật quý nổi bật bằng vị trí, hình dáng và chút phản sáng. Viền tương tác chỉ xuất hiện khi nhìn gần hoặc quét đúng cách. Không làm mọi tài nguyên phát sáng từ xa.

### 17.4. Bộ tài nguyên có thể tái sử dụng

- Một nhóm nhỏ đá, cây, tảo và san hô có biến thể kích thước, xoay và màu.
- Bộ xây dựng mô-đun: sàn, cột, tường, mái, cầu thang, lan can.
- Các mô-đun xác tàu ghép được nhiều bố cục nhưng mỗi tàu chính cần điểm nhận diện riêng.
- Định nghĩa vật phẩm trỏ đến mẫu mô hình và icon dùng chung.
- Texture cho đồ nhỏ bắt đầu khoảng 512–1024 px nếu cần; chỉ nâng độ phân giải khi chất lượng nhìn gần đòi hỏi.
- Dùng chung vật liệu, bảng màu hoặc atlas ở nơi hợp lý; không gom mọi thứ vào một atlas khổng lồ bất tiện.
- Âm thanh và nhạc cũng có ngân sách dung lượng; dùng định dạng phù hợp nền tảng và kiểm tra chất lượng sau nén.

Low-poly không tự bảo đảm nhẹ. Số vật thể, số lượt vẽ, shader nước, lớp trong suốt, bóng, texture, animation và âm thanh đều cần đo.

### 17.5. Nước và hiệu ứng

Bản đầu ưu tiên mặt nước đơn giản với chuyển động nhẹ, màu theo độ sâu và chuyển trạng thái khi camera vào nước. Dưới nước dùng fog, chuyển màu và ít hạt. Hiệu ứng ánh sáng đẹp hơn có thể thêm khi đã đo ngân sách.

Không cần mô phỏng sóng vật lý, phản chiếu chính xác, ray tracing hoặc volumetric phức tạp để chứng minh gameplay. Hình ảnh thực tế phải kiểm tra trong cảnh chơi, không suy ra từ ảnh concept.

Ảnh minh họa tùy chọn: [vuc-xanh-phong-cach-hinh-anh.png](vuc-xanh-phong-cach-hinh-anh.png). Ảnh đã được tạo bằng công cụ Imagegen trong cuộc trao đổi; không phải screenshot của game đã triển khai. Tài liệu vẫn đủ dùng nếu người nhận chỉ có file Markdown này. Những con số và icon trong ảnh là minh họa bố cục, không ghi đè luật gameplay.

## 18. Giao diện và âm thanh

### 18.1. HUD lấy cảm hứng từ máy tính lặn

Nền xanh đậm mờ vừa đủ, chữ trắng ngà, biểu tượng nét đơn giản, góc bo nhẹ. Dùng một font có đủ dấu tiếng Việt; đề xuất Noto Sans. Kiểm tra giấy phép và glyph khi đóng gói.

**Trên đảo:** la bàn mảnh phía trên, cụm máu/đói/khát nhỏ, 5–6 ô công cụ phía dưới, thông báo tương tác theo hướng nhìn.

**Dưới biển:** ưu tiên khí thở, độ sâu và hướng quay về. Tải trọng xuất hiện rõ khi gần đầy. Nguy hiểm làm thông tin liên quan nổi bật hơn, không che trung tâm nhìn.

- Chữ và số đọc được ở độ phân giải mục tiêu; có tùy chọn tăng tỷ lệ UI.
- Lệnh tương tác dùng tên rõ như “Lấy đồng”, “Mở kho”, “Nạp khí”.
- Icon luôn có tooltip hoặc nhãn ở menu, không bắt ghi nhớ mọi hình.
- Mục tiêu hiện tại ngắn; chi tiết nằm trong nhật ký.
- Minimap hoặc bản đồ chỉ cho thông tin đã khảo sát; không tự tiết lộ mọi kho báu.
- Cảnh báo phải có thứ tự ưu tiên; không phát cùng lúc quá nhiều tiếng và popup.

### 18.2. Menu túi đồ, chế tạo và xây dựng

Bố cục nhất quán: trái là nhóm, giữa là danh sách hoặc ô đồ, phải là thông tin vật đang chọn. Công thức hiển thị có/thiếu bao nhiêu, công dụng, điều kiện xưởng và gợi ý nguồn vật liệu đã biết.

Khối lượng hiện tại/tối đa luôn rõ trong túi. Cho chuyển nhanh, gộp chồng và so sánh trang bị cơ bản. Vật phẩm nhiệm vụ có dấu riêng để tránh bỏ nhầm.

Đặt công trình có preview trong suốt, xoay, hủy và lý do không hợp lệ như “thiếu điểm tựa”. Thông báo lỗi không được chỉ là một tiếng bíp.

### 18.3. Âm thanh

- Trên đảo: sóng, gió, chim thưa, tiếng dụng cụ và âm căn cứ hoạt động.
- Dưới biển: âm trầm nhẹ, bọt khí, thiết bị và tín hiệu có hướng khi phù hợp.
- Cảnh báo khí có mức tăng dần, đủ nghe nhưng không gây căng thẳng liên tục.
- Có chỉnh âm lượng tổng, hiệu ứng, nhạc và tắt rung/flash nếu được dùng.
- Nguồn âm quan trọng có thể đi kèm gợi ý hình ảnh.

Âm thanh nâng chất lượng cảm giác tốt mà không cần tăng chi tiết mô hình; vẫn phải kiểm soát dung lượng và số nguồn phát đồng thời.

## 19. Phân biệt dung lượng, hiệu năng và save

| Vấn đề | Thành phần chính | Cách xử lý |
|---|---|---|
| Dung lượng cài / tải | Mô hình, texture, âm thanh, dữ liệu nội dung, runtime | Tái sử dụng tài nguyên, nén đúng, bỏ dữ liệu phát triển khỏi bản phát hành |
| RAM / VRAM và FPS | Những gì đang nạp và vẽ / mô phỏng | LOD, tải khu vực gần, giảm vật thể/hiệu ứng, tối ưu sau đo |
| Kích thước save | Trạng thái lâu dài của thế giới và người chơi | ID ổn định, chỉ lưu thuộc tính cần thiết và thay đổi |

Chia khu vực để chỉ nạp vùng gần chủ yếu giúp bộ nhớ và thời gian xử lý; nó không tự làm nhỏ tổng bộ cài. Nén file không tự bảo đảm giảm RAM khi chạy.

### 19.1. Quy tắc save

- Định nghĩa tài nguyên, mô hình, texture và âm thanh nằm trong bộ game; không nhúng lại vào save.
- Lưu seed nếu có sinh ngẫu nhiên; luôn kèm phiên bản bản đồ/generator.
- Đối tượng tĩnh có ID ổn định; save ghi sự thay đổi như đã lấy, đã mở, đã khai thác và thời điểm hồi.
- Công trình người chơi có mã mẫu, ID instance, vị trí, hướng, độ bền và trạng thái vận hành.
- Kho chứa item ID, số lượng và thuộc tính instance cần thiết.
- Lưu người chơi: vị trí, máu/đói/khát/khí, trang bị, túi, tiến trình, điểm hồi sinh.
- Lưu túi thất bại, nhiệm vụ, bản thiết kế và vật phẩm độc nhất.
- Cá trang trí hoặc hạt nước có thể tạo lại khi nạp vùng. Sinh vật liên quan nhiệm vụ cần trạng thái riêng.
- Dùng thời gian mô phỏng cho hồi tài nguyên, thực phẩm và sản xuất. Không mặc định xử lý tiến triển offline.

### 19.2. Ví dụ cấu trúc dữ liệu

Đây là schema minh họa do dự án tự định nghĩa, không phải định dạng hiện có của repo hay API của engine:

```json
{
  "schema_version": 1,
  "game_version": "prototype-0.1",
  "world_id": "island-001",
  "world_seed": 18421,
  "world_gen_version": 1,
  "simulation_time_seconds": 1800,
  "player": {
    "position": [12.5, 3.0, -8.0],
    "health": 85,
    "hunger": 70,
    "thirst": 65,
    "oxygen_remaining_seconds": 240,
    "oxygen_capacity_seconds": 360,
    "equipped_tool_id": "knife_basic",
    "respawn_point_id": "shelter-001",
    "inventory": [{"item_id": "copper_scrap", "quantity": 4}]
  },
  "unlocks": ["air_pump_manual"],
  "quests": {"restore_generator": "active"},
  "world_changes": {
    "opened_container_ids": ["wreck-01-box-02"],
    "depleted_nodes": [
      {"id": "reef-copper-017", "respawn_at_simulation_seconds": 5400}
    ]
  },
  "buildings": [
    {
      "instance_id": "chest-001",
      "definition_id": "wood_chest",
      "position": [10.0, 3.0, -6.0],
      "rotation_y_degrees": 90,
      "durability": 100,
      "contents": [{"item_id": "wood", "quantity": 12}]
    }
  ],
  "dropped_bags": [],
  "unique_rewards_claimed": ["starter_air_tank"]
}
```

Các ID trong ví dụ phải được định nghĩa trong danh mục trước khi dùng. Tài liệu này không khẳng định những ID đó đã có trong mã nguồn.

### 19.3. Độ tin cậy của lưu và tải

- Có schema version, kiểm tra kiểu, giới hạn số lượng và ID hợp lệ trước khi áp dụng.
- Không tạo scene hoặc chạy mã theo đường dẫn tùy ý lấy từ save.
- Save xong phải giữ được tính nhất quán giữa đồ trong túi, trong kho và trên mặt đất.
- Giữ bản sao lưu tốt gần nhất; khi hỏng, báo lỗi và cho khôi phục, không im lặng ghi đè bằng trạng thái rỗng.
- Desktop: ghi file tạm, kiểm tra và thay thế theo khả năng nền tảng; có backup cho trường hợp mất điện.
- Browser: chọn cơ chế lưu phù hợp, xử lý lỗi ghi/quota và giao dịch; không giả định lưu luôn thành công.
- Tối thiểu có lưu thủ công, autosave sau chuyển đồ hoặc mốc quan trọng, và xuất/nhập backup khi nền tảng hỗ trợ.
- Thử autosave định kỳ khoảng 60 giây; gom các lần thay đổi gần nhau, không ghi mỗi frame.
- Nếu save dưới nước, khôi phục đúng trạng thái và tạm dừng trước khi người chơi tiếp tục; tải lại không được tự nạp đầy khí.
- Bản 3D dùng tên save riêng. Không ghi đè `abyss_haven_save_v1`; chỉ chuyển đổi save cũ khi đã có quy tắc và kiểm thử rõ.

JSON dễ đọc và phù hợp prototype. Chỉ chuyển sang nhị phân/nén khi số liệu cho thấy cần, giữ công cụ kiểm tra và migration. Không lưu một chuỗi lịch sử vô hạn mọi sự kiện nếu chỉ cần trạng thái cuối.

## 20. Kiến trúc triển khai đề xuất

### 20.1. Những trách nhiệm cần tách

| Module | Trách nhiệm | Phụ thuộc chính |
|---|---|---|
| `content-data` | Định nghĩa vật phẩm, recipe, gear, biome, công trình | Không phụ thuộc UI |
| `world` | Khu vực, nước, ID tĩnh, điểm tương tác | `content-data` |
| `player` | Đi/bơi, camera, chỉ số sinh tồn | `world`, `content-data` |
| `inventory-crafting` | Túi, kho, khối lượng, chế tạo | `content-data` |
| `building` | Preview, đặt, tháo, công trình chức năng | `world`, `inventory-crafting` |
| `progression` | Khám phá, nghiên cứu, nhiệm vụ | Trạng thái thế giới và sự kiện gameplay |
| `persistence` | Lưu/tải snapshot có version | Hợp đồng trạng thái của các hệ thống |
| `presentation` | Render, UI, hiệu ứng và âm thanh | Đọc trạng thái, gửi yêu cầu thao tác |

Tên trên là ranh giới trách nhiệm, không bắt buộc mỗi module là một dịch vụ hay một framework. Với prototype dùng cấu trúc đơn giản và ít lớp.

UI không tự cộng/trừ tài nguyên; nó gửi yêu cầu cho logic game. Dữ liệu mẫu không chứa trạng thái instance. Sửa độ bền một bình không được sửa luôn mọi bình cùng loại.

Các hằng số cân bằng nằm trong dữ liệu cấu hình có đơn vị rõ: giây, mét quy ước, kg, số lượng. Không rải số trực tiếp trong UI và logic va chạm.

### 20.2. Lựa chọn runtime 3D

**Chưa có engine 3D được chủ dự án chỉ định trong cuộc trao đổi.** Repo đang có runtime web 2D, không phải một dự án Godot/Unity đã được xác nhận.

Đề xuất nếu chọn desktop offline cho bản 3D: đánh giá **Godot 4.x + GDScript**, bắt đầu bằng scene nhỏ và renderer phù hợp máy thử. Nếu quyết định tiếp tục web 3D, cần ghi rõ thư viện/rendering stack và thay đổi chính sách dependency; không tự chế engine để cố giữ khẩu hiệu zero-dependency.

Chủ dự án đã chấp nhận hướng 3D về hình ảnh, nhưng tài liệu này không biến một lựa chọn engine cụ thể thành quyết định đã chốt. Anti có thể đề xuất lựa chọn kỹ thuật và giải thích trong P0, giữ nguyên prototype cũ trong khi chứng minh hướng mới.

Không thêm backend, tài khoản, cloud database hoặc multiplayer chỉ để lưu game chơi đơn. Local save là đủ cho lát cắt đầu.

### 20.3. API chính thức tham khảo nếu chọn Godot

| Việc | Khối API đã đối chiếu tài liệu |
|---|---|
| Điều khiển nhân vật | `CharacterBody3D.velocity`, `move_and_slide()`, chế độ grounded/floating |
| Nhận biết vùng nước | `Area3D`, `CollisionShape3D`, tín hiệu `body_entered` / `body_exited` |
| Tương tác hướng nhìn | `RayCast3D.is_colliding()`, `get_collider()`, `get_collision_point()` |
| Kiểm tra công trình | `PhysicsDirectSpaceState3D.intersect_shape()` và `PhysicsShapeQueryParameters3D` |
| Định nghĩa nội dung | `Resource` tùy chỉnh, thuộc tính `@export` |
| Tạo công trình từ mẫu | `PackedScene.instantiate()` |
| Save cục bộ | `FileAccess`, `JSON`, đường dẫn `user://` |

Vận động bơi, lực nổi, khí và dòng chảy vẫn là logic tự triển khai. `Area3D` không tự làm nhân vật bơi. Resource định nghĩa có thể được dùng chung; không thay đổi trực tiếp nó để lưu trạng thái từng vật phẩm.

Danh sách API chỉ là điểm bắt đầu. Khóa phiên bản engine rồi đọc tài liệu tương ứng, không sao chép tham số từ phiên bản khác hoặc đoán một phương thức phải tồn tại.

## 21. Lát cắt chơi được đầu tiên: khoảng 2–3 giờ

### 21.1. Phạm vi cần có

- Một đảo nhỏ với chỗ xây đủ dùng và điểm lên bờ ổn định.
- Một đầm phá và một rạn sâu hơn; chưa cần sáu biome.
- Một tàu nhỏ tiếp cận được bằng đồ ban đầu, chứa mô-đun máy cắt.
- Một tàu đắm chính với khoang khóa, đường đi rõ và máy phát điện thu hồi.
- Đi, bơi, lên bờ, camera và tương tác cơ bản.
- Máu, đói, khát, thể lực và khí.
- Thực phẩm, nước uống, nấu và nguồn cung an toàn.
- Túi, kho, giới hạn khối lượng và khoảng 12–18 loại tài nguyên/vật tư thiết yếu.
- Bộ lặn ban đầu và một mức nâng cấp có tác động rõ.
- Đèn và máy cắt; công cụ còn lại để sau.
- Sáu công trình chức năng đầu: mái che, bếp, bồn nước, rương, bàn chế tạo và trạm nạp khí tay.
- Một bộ ghép nền/tường/mái đơn giản để căn cứ có tính cá nhân.
- Một sinh vật nguy hiểm có tín hiệu và cách né; vài sinh vật trang trí.
- Mục tiêu có hướng dẫn, save/load, chết và lấy lại chiến lợi phẩm.
- HUD, túi/chế tạo và chế độ đặt công trình đủ dùng bằng tiếng Việt.

Bàn nghiên cứu, máy móc cao cấp và điện có thể bắt đầu ở dạng đơn giản theo nhiệm vụ. Sau khi lấy máy phát, lắp nó vào một vị trí căn cứ và bật một đèn hoặc máy mẫu để thể hiện thành quả rõ ràng.

### 21.2. Chuỗi chơi mẫu

| Khoảng thời gian thử | Trải nghiệm |
|---|---|
| 0–15 phút | Tỉnh dậy, học nhặt/dùng đồ, kiếm nước/thức ăn, xác định điểm trú |
| 15–35 phút | Dựng công trình đầu, nhận/sửa bình và khảo sát vùng nông |
| 35–70 phút | Có trạm khí, chuyến thu hồi đầu, tìm mô-đun và vị trí khoang khóa |
| 70–120 phút | Nâng trang bị, chế máy cắt, thử tàu đắm và quyết định quay về |
| 120–180 phút | Thu hồi máy phát, lắp tại căn cứ, thấy ánh sáng/máy hoạt động và tín hiệu mới |

Các khoảng là giả thuyết cho người chơi mới, không phải thời gian khóa nhiệm vụ. Người chơi giỏi hoàn thành sớm vẫn hợp lệ. Nếu hết nội dung trong 45 phút, bổ sung tương tác có ý nghĩa trước khi tăng chi phí công thức.

Lát cắt này rút gọn tiến trình để kiểm tra cả vòng mở công cụ và cấp điện trong một phiên. Việc có máy phát sau 2–3 giờ ở prototype không tự thay thế mốc điện 10–22 giờ đang dự kiến cho bản đầy đủ; sau thử nghiệm cần cân lại hai cấu hình riêng.

### 21.3. Điều kiện thành công

Người chơi hiểu vì sao mình lặn, biết mình đang chuẩn bị cho điều gì, quay về với đồ hữu ích, xây được thứ giúp chuyến sau tốt hơn và muốn xuống tiếp. Một người mới cần hoàn thành phần đầu mà không phải có lập trình viên ngồi giải thích mọi thao tác.

## 22. Kế hoạch triển khai cho Anti

Mỗi giai đoạn tạo ra một trạng thái có thể chạy và kiểm tra. Lưu kết quả, lệnh đã chạy và vấn đề còn lại vào tài liệu handoff của repo. Không nhận thành công chỉ vì có đủ file hoặc hết lỗi cú pháp.

### P0 — Khảo sát repo và quyết định nền tảng

**Làm:** đọc `AGENTS.md`, `README.md`, `HANDOFF.md`, `package.json`, mã trạng thái và world generation; kiểm tra nhánh, thay đổi chưa commit và đường chạy hiện tại. Chạy bản cũ nếu môi trường cho phép. Ghi rõ phần giữ, phần tái dùng, phần làm mới; chọn runtime phù hợp hướng 3D và ghi phiên bản.

**Nguồn:** các file repo ở mục 2; tài liệu chính thức của runtime được chọn; các nguồn ở mục 28.

**Nghiệm thu:** có bản đồ trách nhiệm module, cấu trúc triển khai mới, lệnh chạy/test thực tế và giải thích cách bảo tồn prototype/save cũ. Nếu thiếu công cụ hoặc không chạy được, ghi đúng giới hạn.

**Tránh:** tự gọi repo là trống; suy ra game là Godot vì tài liệu có ví dụ Godot; cài nhiều framework trước khi có cảnh kiểm chứng; báo test cũ đã pass nếu chỉ đọc HANDOFF.

### P1 — Cảm giác đi, bơi và tương tác

**Làm:** dựng đảo blockout, mặt nước, cầu tàu, một tuyến lặn; đi/bơi/lên bờ, camera, tương tác nhặt đồ, khí và tạm dừng. Nếu dùng Godot, lấy pattern từ `CharacterBody3D`, `Area3D`, `RayCast3D` theo mục 20.3.

**Nguồn:** mục 6, 8, 9 và tài liệu nhân vật/va chạm của engine.

**Nghiệm thu:** hoàn thành nhiều lượt xuống nước–lên bờ, khí thay đổi theo thời gian mô phỏng, UI đúng và không mắc ở bến. Kiểm tra ở ít nhất hai mức FPS khác nhau để phát hiện logic phụ thuộc frame.

**Tránh:** làm tàu lặn, hệ sóng hoặc cả sáu biome trước khi bơi thấy ổn; coi build/headless thành công là đã kiểm tra camera.

### P2 — Thu thập, sinh tồn và chế tạo

**Làm:** định nghĩa vật phẩm và recipe, túi/khối lượng/kho, đồ ăn/nước, bếp, công cụ cơ bản; đặt nguồn nguyên liệu theo đường tiến triển không vòng lặp.

**Nguồn:** mục 7, 10, 11 và pattern dữ liệu bất biến của runtime. Với Godot đọc phần custom Resources.

**Nghiệm thu:** một vòng lấy đồ–về kho–chế tạo–chuẩn bị chuyến mới chạy được. Thử túi đầy, thiếu đồ, gộp chồng và thao tác hủy; tổng vật phẩm không tự tăng hoặc mất.

**Tránh:** đặt giá trực tiếp trong UI; trừ nguyên liệu trước khi biết có thể tạo đồ; bắt người chơi tìm vật liệu nằm sau chính công cụ đang chế.

### P3 — Căn cứ, save/load và phục hồi thất bại

**Làm:** bộ ghép căn cứ, công trình chức năng, preview/kiểm tra chỗ đặt; snapshot save có version, backup và lỗi tải; chết, túi rơi, hồi sinh và lấy lại đồ.

**Nguồn:** mục 12, 14, 19; tài liệu shape query, serialization và storage của nền tảng.

**Nghiệm thu:** đóng/mở game giữ công trình, kho, nhiệm vụ, túi rơi và tài nguyên đã lấy; tải lại nhiều lần không nhân đồ. Save hỏng có thông báo và đường phục hồi. Đặt chồng hoặc hủy không mất vật tư.

**Tránh:** serialize cả engine scene làm save mặc định; dùng index trong mảng làm ID lâu dài; ghi save mỗi frame; ghi đè khóa save 2D.

### P4 — Lát cắt khám phá có mục tiêu

**Làm:** tàu nhỏ, mô-đun cắt, tàu đắm có cửa khóa, sinh vật có báo trước, nhật ký mục tiêu, máy phát thu hồi và kết quả ở căn cứ.

**Nguồn:** mục 8, 10, 13, 16 và 21; mẫu input/animation/va chạm thực có trong runtime.

**Nghiệm thu:** một phiên chơi mới có thể đi từ đầu tới máy phát bằng các cơ chế trong game; không cần lệnh debug; vật độc nhất luôn tìm được và không nhận lặp. Có thể né sinh vật thay vì bắt buộc giết.

**Tránh:** loot ngẫu nhiên khóa nhiệm vụ; tăng máu địch để kéo thời gian; cho UI marker xuyên toàn bản đồ thay cho thiết kế dẫn đường.

### P5 — Mỹ thuật, UI và tối ưu dựa trên đo

**Làm:** thay blockout theo style low-poly mềm, dùng vật liệu và mẫu dùng chung; hoàn thiện HUD tiếng Việt, phản hồi tương tác và âm thanh; đo cảnh căn cứ và cảnh dưới nước.

**Nguồn:** mục 17, 18, 23; tài liệu profiler, import texture, LOD và renderer của engine được chọn.

**Nghiệm thu:** silhouette rõ, lối đi đọc được ở cả hai môi trường, cảnh báo có chữ/icon, bảng menu không tràn; ghi số FPS/frame time, RAM/VRAM nếu có và kích thước bản build trên máy thử đã nêu.

**Tránh:** tăng độ sáng toàn biển để chữa thiếu dẫn đường; chọn hiệu ứng đẹp trong ảnh nhưng làm game khó đọc; tuyên bố nhẹ chỉ vì mô hình ít polygon.

### P6 — Chơi thử, cân bằng và bàn giao

**Làm:** chạy checklist mục 25, chơi từ save mới, lấy ý kiến người mới, sửa các điểm kẹt; cập nhật công thức và thông số theo dữ liệu. Cung cấp hướng dẫn chạy, build có thể mở và báo cáo giới hạn.

**Nguồn:** mục 23–27; tài liệu test/export chính thức và test hiện có trong repo.

**Nghiệm thu:** vòng chơi hoàn chỉnh, không lỗi chặn tiến trình, số liệu thử và hạn chế được ghi trung thực; `HANDOFF.md` phản ánh trạng thái mới. Xác định có nên mở rộng hay cần sửa cảm giác trước.

**Tránh:** mở thêm biome để che lỗi nền; gọi game đã có 80 giờ nội dung vì viết mục tiêu đó trong README; báo visual test thành công nếu mới chạy unit test.

### Sau P6 — Mở rộng từng vùng

Chỉ sau khi lát cắt ổn mới thêm đảo khác, hang, nghiên cứu nâng cao, trạm tiền tiêu, tàu máy, núi lửa, tàu lặn và vực sâu. Mỗi vùng lặp lại chu trình thiết kế → blockout → chơi thử → mỹ thuật → đo hiệu năng. Mỗi lần thay schema/generator cần kế hoạch giữ hoặc chuyển save.

## 23. Ngân sách hiệu năng và dữ liệu để thử

Các giá trị sau là **mốc thử đề xuất**, chưa phải thông số phần cứng tối thiểu hoặc số liệu đo được.

| Hạng mục | Mục tiêu thử | Cách kiểm tra |
|---|---|---|
| Hiệu năng | Hướng tới 60 FPS ở 1080p trên một PC tham chiếu được ghi rõ | Đo frame time ở căn cứ, rạn, tàu; ghi cấu hình và thiết lập |
| Mức đồ họa thấp | Hướng tới ít nhất 30 FPS ổn định trên máy thử yếu hơn nếu có | Giảm bóng, hạt, khoảng nhìn và hiệu ứng nước; đo lại |
| Lưu/tải | Không có giật đáng chú ý trong cảnh thông thường | Đo thời gian và spike, không chỉ kích thước file |
| Save chuẩn prototype | Thử giữ dưới 1 MiB với 500 công trình/đối tượng persistent trong fixture | Đếm byte thực; fixture phải gồm cả nội dung kho và world changes |
| Bản build prototype | Ngân sách ban đầu khoảng 200 MiB, tách rõ runtime và assets | Đo file phân phối; điều chỉnh sau P0 theo engine/nền tảng |
| Tính ổn định | Một phiên 30–60 phút không lỗi chặn hoặc bộ nhớ tăng liên tục bất thường | Lặp di chuyển giữa vùng, xây/tháo, save/load |

Mục tiêu save không bao gồm screenshot/thumbnail. Với browser phải đối chiếu quota thực tế và có xử lý khi hết chỗ; không xem 1 MiB là quyền được bảo đảm. Bản đồ và bộ sưu tập lớn hơn có thể tăng dữ liệu; xem xu hướng tăng trước khi nén tối ưu.

LOD và tải vùng gần phục vụ chi phí chạy. Giảm độ phân giải/nén texture phục vụ dung lượng và bộ nhớ tùy cấu hình. Đo riêng từng vấn đề để tránh tối ưu sai chỗ.

## 24. Phương pháp cân bằng và chơi thử

### 24.1. Chỉ số cần ghi

Không cần dịch vụ analytics ngoài. Log cục bộ hoặc bảng ghi thủ công là đủ ở prototype.

| Chỉ số | Câu hỏi cần trả lời |
|---|---|
| Thời gian tới chuyến lặn đầu | Người chơi vào phần hay đủ sớm không? |
| Thời gian chuẩn bị so với khám phá | Có quá nhiều việc lặt vặt trước mỗi chuyến không? |
| Khí còn khi về và nguyên nhân chết | Rủi ro có đọc được, có thời gian phản ứng không? |
| Giá trị của chuyến đi | Có chuyến dài nhưng không mang lại ích lợi không? |
| Số lần lặp một tuyến để chế món bắt buộc | Có bị ép farm một chỗ không? |
| Thời điểm nâng cấp công trình/trang bị | Nâng cấp có đến quá sớm hoặc quá muộn không? |
| Thời gian đi lại tuyến đã biết | Có cần mở phương tiện/trạm sớm hơn không? |
| Lúc người chơi hỏi phải làm gì | Dẫn đường và mục tiêu đang thiếu ở đâu? |
| Thời gian hồi phục sau chết | Có gây vòng lặp nghèo và kẹt tiến trình không? |

### 24.2. Dấu hiệu cần chỉnh

- Nhiều người chết lần đầu mà không hiểu vì sao: sửa tín hiệu, UI hoặc luật trước khi chỉ giảm sát thương.
- Về nhà thường còn gần đầy khí và túi: kiểm tra độ hấp dẫn tuyến, khoảng cách và sức chứa.
- Liên tục về vì túi đầy khi vẫn còn nhiều khí: kiểm tra khối lượng hoặc tạo phương án vận chuyển.
- Hơn khoảng 20% thời gian giữa game dành cho ăn uống và nạp vật tư cơ bản: xem lại tự động hóa và tiện ích.
- Một công cụ mới chỉ tăng số, không thay đổi tuyến hoặc lựa chọn: thiết kế lại giá trị của nâng cấp.
- Người chơi bỏ căn cứ vì không hữu ích: tăng tác dụng công trình trước khi thêm đồ trang trí.
- Người chơi chỉ chạy theo marker: bổ sung thông tin môi trường và mục tiêu khảo sát.

Các ngưỡng là tín hiệu để điều tra, không phải quy tắc cứng. Quan sát hành vi và lời giải thích của người chơi cùng với số liệu.

### 24.3. Cách thử

Thử với người chưa biết game; nếu có điều kiện dùng ít nhất 3–5 người ở vòng prototype. Quan sát mà không nhắc từng bước. Ghi điểm bối rối, điều họ muốn làm tiếp và lý do bỏ cuộc. Thay một nhóm thông số có quan hệ mỗi lần, ghi thay đổi và thử lại.

Không suy rộng kết luận của một người sang toàn bộ 60–80 giờ. Một lát cắt hay chỉ chứng minh vòng chơi có tiềm năng; game dài cần nhiều nội dung và nhiều vòng thử hơn.

## 25. Checklist nghiệm thu cụ thể

### 25.1. Gameplay và tiến trình

- [ ] Bắt đầu từ save mới và tìm được thức ăn, nước, nơi trú.
- [ ] Có thể nhận/sửa bình đầu mà không cần tài nguyên vùng khóa.
- [ ] Bơi, lên bờ và tương tác không mắc ở mép nước.
- [ ] Khí, đói, khát và thể lực dùng thời gian đúng; pause không làm giảm chỉ số.
- [ ] Mỗi công cụ quan trọng có tác dụng đúng và mở đường được dự định.
- [ ] Có đường thực tế tới các địa điểm bắt buộc với trang bị đúng giai đoạn.
- [ ] Hoàn thành chuỗi máy cắt → khoang tàu → máy phát → căn cứ hoạt động.
- [ ] Không buộc lặp một tuyến nhiều lần chỉ để đủ nguyên liệu vụn.
- [ ] Người chơi hiểu cảnh báo quay về; ước tính không dẫn xuyên đá.
- [ ] Có mục tiêu rõ sau một chuyến trở về hoặc thất bại.

### 25.2. Kinh tế và xây dựng

- [ ] Cất/lấy/chia/gộp đồ giữ đúng tổng số lượng.
- [ ] Túi đầy không xóa hoặc nhân vật phẩm.
- [ ] Công thức thiếu nguyên liệu hoặc thao tác hủy không trừ đồ.
- [ ] Xây chồng, đặt ngoài nền hoặc không có điểm tựa bị từ chối có lý do.
- [ ] Xây/tháo liên tục không tạo lợi tài nguyên vô hạn.
- [ ] Đồ trong rương không mất khi di chuyển/tháo hoặc bị hỏng.
- [ ] Trang bị sửa được bằng nguồn vật liệu tiếp cận được.
- [ ] Thất bại không làm mất đường phục hồi tối thiểu.

### 25.3. Save/load

- [ ] Round-trip giữ đúng người chơi, đồ, công trình, kho, unlock và nhiệm vụ.
- [ ] Container đã mở và phần thưởng độc nhất không cấp lại sau reload.
- [ ] Tài nguyên khai thác và timer hồi giữ đúng thời gian mô phỏng.
- [ ] Túi chết còn tồn tại đúng sau lưu, tải và chết tiếp.
- [ ] Save dưới nước không tự nạp khí hoặc xóa nguy hiểm.
- [ ] Save hỏng/truncated, phiên bản lạ, ID không hợp lệ có xử lý an toàn.
- [ ] Lỗi ghi/hết dung lượng được thông báo; không ghi nhận giả là đã lưu.
- [ ] Backup hoặc xuất/nhập khôi phục được qua một lần đóng mở ứng dụng.
- [ ] Save 2D cũ không bị ghi đè bởi bản 3D.

### 25.4. Hình ảnh, UX và hiệu năng

- [ ] Nhận được vật tương tác, đường đi và sinh vật ở cả biển nông/lạnh tối.
- [ ] Khí và hướng về dễ đọc trong lúc bơi.
- [ ] Chữ tiếng Việt đủ dấu; menu không tràn ở độ phân giải mục tiêu.
- [ ] Cảnh báo không chỉ dùng màu, có thể giảm rung/flash nếu áp dụng.
- [ ] Chơi thử trực tiếp xác nhận camera/input/render; headless không thay thế mục này.
- [ ] Số liệu FPS/frame time, bộ nhớ nếu đo được và kích thước build được ghi với cấu hình máy.
- [ ] Hướng dẫn chạy khớp file và phiên bản thật.

Ưu tiên automated test cho logic dễ sai: công thức, khối lượng, thao tác kho, unlock, save round-trip, chống nhận lặp và đường tiếp cận. Dùng chơi thử để đánh giá cảm giác bơi, khả năng nhìn và nhịp khám phá. Không viết test chỉ để khẳng định lại hằng số đã gán mà không chứng minh hành vi.

## 26. Lệnh và bàn giao giữa các máy

### 26.1. Với prototype web hiện có

Từ root repo sau khi đã kiểm tra trạng thái Git và có Node phù hợp:

```bash
npm start
npm test
```

Không tự chạy `npm install` nếu không có dependency mới được quyết định. Trước khi đồng bộ máy khác, kiểm tra thay đổi cục bộ; không dùng reset/force-push để bỏ qua xung đột. `git pull --ff-only` chỉ dùng khi working tree và tình trạng branch cho phép.

### 26.2. Nếu P0 chọn Godot

Ví dụ sau giả định `godot` trỏ tới editor binary trong PATH, đang đứng ở thư mục dự án Godot đã được tạo. Đây là mẫu lệnh tương lai, **không phải lệnh đã chạy thành công trong repo hiện tại**.

```powershell
godot --version
godot --headless --path . --import
godot --path .
```

Sau khi Anti đã tạo smoke test thực sự tại `tests/smoke_test.gd`:

```powershell
godot --headless --path . --script res://tests/smoke_test.gd
```

Script CLI phải dùng kiểu gốc phù hợp như `SceneTree` hoặc `MainLoop`. Lệnh export chỉ dùng sau khi có preset đúng tên, export templates phù hợp và thư mục đầu ra:

```powershell
New-Item -ItemType Directory -Path builds -Force
godot --headless --path . --export-release "Windows Desktop" builds/VucXanh.exe
```

Tên preset trong ví dụ phải trùng cấu hình thực tế. Không coi import hoặc export thành công là bằng chứng gameplay đúng. Cập nhật lệnh theo phiên bản được khóa.

### 26.3. Nội dung phải ghi khi kết thúc một giai đoạn

- Nhánh/commit đang làm và phần đã thay đổi.
- Cách chạy chính xác, phiên bản runtime và vị trí build.
- Hệ thống nào dùng thật, phần nào còn mock hoặc blockout.
- Lệnh test đã chạy và kết quả; lỗi hoặc kiểm tra chưa thực hiện.
- Kết quả chơi trực tiếp và máy đã dùng, nếu có.
- Thông số cân bằng thay đổi và lý do.
- Phiên bản save và cách giữ dữ liệu cũ.
- Bước tiếp theo nhỏ nhất cùng tiêu chí hoàn thành.

Tài liệu thiết kế này nên đặt tại `docs/VUC_XANH_GAME_DESIGN_HANDOFF.md` khi đưa vào repository. Đây là vị trí đề xuất để Anti lưu, không phải khẳng định đã có file đó trên GitHub. Nếu mang ảnh concept theo, giữ ảnh cạnh tài liệu hoặc sửa đường dẫn tương đối.

## 27. Giới hạn phạm vi và rủi ro

**Ngoài prototype:** multiplayer/co-op, server tài khoản, cloud save, giao thương, NPC phức tạp, thế giới vô hạn, hệ dòng chảy vật lý toàn biển, phá hủy kết cấu chi tiết, thời tiết tác động offline, kỹ năng hàng trăm nút, monetization và nội dung 80 giờ.

| Rủi ro | Hướng xử lý |
|---|---|
| Từ 2D sang 3D lớn hơn dự kiến | Bảo tồn bản cũ, chứng minh scene đi/bơi nhỏ trước |
| Khám phá lặp lại | Địa điểm có cấu trúc riêng, công cụ mở đường mới |
| Sinh tồn gây phiền | Nguồn sống ổn định và tự động hóa theo tiến trình |
| Farm kéo dài giả tạo | Đo số chuyến và thời gian; giảm giá hoặc tăng nguồn hợp lý |
| Save mất/nhân đồ | ID ổn định, snapshot nhất quán, backup và test round-trip |
| Người chơi lạc/chết thiếu thông tin | Dấu đường, cảnh báo, gợi ý hướng về và cách phục hồi |
| Low-poly vẫn nặng | Đo shader, vật thể, texture, bóng và bộ nhớ, rồi tối ưu |
| Không đủ nội dung cho thời lượng mục tiêu | Đánh giá lại phạm vi thay vì tăng thời gian chờ |

Các quyết định còn mở cần ghi ở P0: nền tảng chính; runtime và phiên bản; máy tham chiếu; mức độ giữ logic bản cũ; cách phân phối build. Chưa có engine 3D, cấu hình máy tối thiểu hoặc dung lượng phát hành cuối được xác nhận trong trao đổi này.

## 28. Nguồn tham khảo và kiểm chứng

Ưu tiên tài liệu chính thức, đối chiếu đúng phiên bản khi triển khai. Các link `stable` có thể thay đổi theo phiên bản; ghi phiên bản thực tế đã chọn trong repo.

### Repository đã đọc

- [Repository Game-Promts](https://github.com/AnthonyNguyen93/Game-Promts)
- [AGENTS.md](https://github.com/AnthonyNguyen93/Game-Promts/blob/main/AGENTS.md)
- [README.md](https://github.com/AnthonyNguyen93/Game-Promts/blob/main/README.md)
- [HANDOFF.md](https://github.com/AnthonyNguyen93/Game-Promts/blob/main/HANDOFF.md)
- [package.json](https://github.com/AnthonyNguyen93/Game-Promts/blob/main/package.json)

### Tài liệu kỹ thuật

- [Godot: CharacterBody3D](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html) — nhân vật và vận động bằng script.
- [Godot: Area3D](https://docs.godotengine.org/en/stable/classes/class_area3d.html) — vùng phát hiện vào/ra.
- [Godot: RayCast3D](https://docs.godotengine.org/en/stable/classes/class_raycast3d.html) — hướng nhìn và tương tác.
- [Godot: PhysicsDirectSpaceState3D](https://docs.godotengine.org/en/stable/classes/class_physicsdirectspacestate3d.html) — truy vấn va chạm.
- [Godot: PhysicsShapeQueryParameters3D](https://docs.godotengine.org/en/stable/classes/class_physicsshapequeryparameters3d.html) — tham số kiểm tra hình khối.
- [Godot: Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html) — dữ liệu định nghĩa và resource tùy chỉnh.
- [Godot: PackedScene](https://docs.godotengine.org/en/stable/classes/class_packedscene.html) — tạo instance từ scene mẫu.
- [Godot: Saving games](https://docs.godotengine.org/en/stable/tutorials/io/saving_games.html) — chọn và serialize trạng thái cần lưu.
- [Godot: File paths](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html) — phân biệt `res://` và `user://`.
- [Godot: FileAccess](https://docs.godotengine.org/en/stable/classes/class_fileaccess.html) — đọc/ghi file và xử lý lỗi.
- [Godot: JSON](https://docs.godotengine.org/en/stable/classes/class_json.html) — parse và stringify dữ liệu.
- [Godot: Command line](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html) — import, chạy script, export và điều kiện.
- [Unity: Project configuration and assets](https://unity.com/how-to/project-configuration-and-assets) — tham khảo nguyên tắc tài nguyên/texture; không hàm ý dự án đã chọn Unity.

Gameplay, cốt truyện, màu sắc, công thức và mục tiêu thời lượng trong tài liệu là đề xuất thiết kế cho VỰC XANH. Chúng cần kiểm chứng bằng prototype, không được trình bày như kết quả nghiên cứu hoặc chơi thử đã có.

## 29. Prompt có thể giao thẳng cho Anti

```text
Hãy phát triển VỰC XANH dựa trên toàn bộ tài liệu VUC_XANH_GAME_DESIGN_HANDOFF.md.
Repo: https://github.com/AnthonyNguyen93/Game-Promts.git

Đọc AGENTS.md, README.md, HANDOFF.md, package.json và khảo sát mã thực tế trước.
Repo đang là Abyss Haven 2D pixel-art Canvas; hướng mới chủ dự án chọn là 3D
góc nhìn thứ nhất, low-poly mềm, đảo nhiệt đới và UI máy lặn tối giản.
Ghi rõ khác biệt và lập hướng triển khai mới, bảo tồn prototype và save cũ.

Trọng tâm game: sinh tồn ban đầu, lặn tìm tài nguyên quý, quyết định quay về,
mang đồ về xây căn cứ và chế công cụ để tiếp cận nơi mới. Tiến trình dài phải
đến từ nội dung và khả năng mới, không phải farm hoặc chờ đợi kéo dài.

Bắt đầu P0 để ghi lựa chọn runtime, phiên bản, cấu trúc và cách kiểm tra.
Engine 3D chưa được chốt; Godot 4.x là đề xuất cho hướng desktop, không phải
một dự án đã có trong repo. Theo tài liệu chính thức của stack được chọn.

Triển khai tuần tự P1–P6 để tạo lát cắt 2–3 giờ: một đảo, hai vùng biển,
túi/kho, ăn/uống/khí, công trình đầu, máy cắt, tàu đắm, máy phát và save/load.
Đừng cố làm cả sáu biome hoặc 80 giờ nội dung trong một lần.

Giữ thông số trong cấu hình có đơn vị rõ. Bảo đảm không kẹt tiến trình,
không nhân/mất đồ, cảnh báo khí dễ hiểu, chết có đường phục hồi.
Mỗi giai đoạn phải chạy được, có kiểm tra phù hợp và cập nhật HANDOFF.md.
Phân biệt kiểm thử tự động, chơi trực tiếp, số liệu đã đo và phần chưa kiểm.
Không báo hoàn thành dựa trên mock, ảnh concept hoặc chỉ hết lỗi cú pháp.

Khi bàn giao: nêu cách chạy/build, phần đã làm, kết quả kiểm tra, giới hạn,
trạng thái save và bước tiếp theo cụ thể. Đọc toàn bộ tài liệu thiết kế;
prompt này chỉ là chỉ dẫn bắt đầu, không thay thế các chi tiết trong file.
```

**Tiêu chuẩn xuyên suốt:** chuyến sau mở được điều gì đó mới; chuyến trở về làm căn cứ tốt hơn; người chơi luôn hiểu mình đang đánh đổi gì và đang hướng tới điều gì.


