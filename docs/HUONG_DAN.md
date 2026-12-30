# Hướng dẫn sử dụng, kiến trúc và mod — Pixel Survival: Godot Remake

## 1. Bạn đang có gì

Đây là **bản remake Godot 4.3 chơi được ngay**, xây dựng từ dữ liệu và art đã giải phẫu của *Pixel Survival Game 2* bản Android 1.99969. Thiết kế chọn hướng **vertical slice cộng đồng, một người chơi**: đủ vòng lặp thu hoạch → chế tạo → chiến đấu → săn thủ lĩnh → nhận thưởng → đổi vùng, với toàn bộ 24 địa danh gốc mở khóa từ đầu. Nó không phải bản sao 1:1 của game thương mại.

### Chạy game

1. Nhấp đôi `run_game.bat` ở thư mục gốc project. Script ưu tiên bản di động trong `build/` và giữ dữ liệu người dùng trong `.localdata/` của project.
2. Hoặc nhấp đôi trực tiếp `build/PixelSurvivalGodot.exe` (cần `PixelSurvivalGodot.pck` nằm cùng thư mục). Bản exe này là Godot 4.3 runtime đổi tên kèm pack đã export, không cần mở editor.
3. Hoặc mở `project.godot` bằng Godot 4.3 và nhấn F5. Có thể dùng engine tải sẵn tại `../ps2_research/tools/godot/Godot_v4.3-stable_win64.exe`.

Màn hình đầu chọn ba độ khó. Nút **BẮT ĐẦU HÀNH TRÌNH** vào vùng đã lưu (lần đầu là Đồng Cỏ I), nút **CHƠI MỚI** xóa tiến trình hiện tại. Game tự lưu sau các thay đổi quan trạng và khi thoát.

## 2. Điều khiển và cách chơi

| Phím / chuột | Tác dụng |
|---|---|
| A / D hoặc ← / → | Đi bộ, va vào tường và địa hình đặc gốc |
| Space / W / ↑ | Nhảy; trọng lực kéo xuống bề mặt tile gốc |
| Shift | Lướt nhanh theo hướng đang nhìn, miễn thương trong lúc lướt, hồi chiêu 1,15 giây |
| J / F / giữ chuột trái | Vung một đường cung trước mặt; trúng mọi quái trong tầm, đồng thời đánh tài nguyên gần đó |
| Q | Hồi máu: ưu tiên món rẻ nhất đủ bù HP thiếu; nếu không có thì dùng món mạnh nhất còn lại |
| C | Xưởng chế tạo + túi đồ + tóm tắt chỉ số và hệ số độ khó |
| M | Bản đồ 24 vùng, đi tới bất kỳ vùng nào |
| P | Xoay vòng độ khó; có thể bấm nút độ khó ở góc phải trên |
| Esc | Đóng bảng chế tạo/bản đồ/kết quả đang mở |

Bạn bắt đầu với **Kiếm Gỗ** và **2 Táo**. Không cần chọn tay trang bị: vũ khí, rìu, cuốc và giáp có bậc/sức mạnh cao nhất trong túi được tự động dùng; chỉ số HUD cập nhật ngay.

### Mẹo solo

- Ở **Dễ** và **Rất dễ**, gục ngã **không mất xu**; cả ba độ khó đều giữ nguyên túi đồ khi hồi sinh. Bạn trở về Pixel Town với HP đầy.
- Pixel Town an toàn, tự hồi HP mỗi giây. Hãy đứng đó hồi máu miễn phí hoặc mở C để chế tạo trước khi đi tiếp.
- Đánh cây 3 lần bằng tay (4 sát thương/lần) hoặc chế **Rìu Gỗ** ngay khi có 3 Gỗ. Rìu Gỗ gây 10 sát thương thu hoạch mỗi nhịp, đủ để hạ cây 34 HP trong 4 nhịp. Rìu đồng 14, rìu sắt 18.
- Cuốc tương ứng dùng cho đá và mọi loại quặng. Tay không chỉ gây 4 sát thương thu hoạch nên vẫn khai thác được, nhưng chậm hơn nhiều.
- **Táo** hồi 30 HP, **Thuốc đỏ** hồi 75 HP, **Thuốc đỏ lớn** hồi 170 HP. Công thức thuốc đỏ: 2 Hoa nguyệt lam + 1 Táo; thuốc lớn: 2 Thuốc đỏ + 3 Hoa.
- Hoa nguyệt lam mọc ngay vùng đầu và hồi lại sau khoảng 20 giây; gỗ hồi sau 28 giây, mỏ quặng 26–38 giây tùy loại.
- Quái rơi nguyên liệu theo xác suất. Da quái vật rơi từ zombie (bắt đầu gặp ở Vùng Độc); Đá quý rơi từ ma, thủ lĩnh và thưởng đấu trường. Vì vậy giáp cao cấp có thể đạt được chỉ bằng thủ lĩnh/đấu trường mà không cần chờ may mắn.
- Ở Đấu trường, bạn có thể thắng lặp lại để tích Đá quý và xu. Ở vùng khám phá đã chinh phục, lần hạ thủ lĩnh sau vẫn cho xu nhưng không lặp lại thưởng đá quý lần đầu.

## 3. Ba độ khó

| Hệ số | Nguyên bản | Dễ — Solo Relaxed | Rất dễ — Power Fantasy |
|---|---:|---:|---:|
| Máu quái | ×1,00 | ×0,65 | ×0,40 |
| Sát thương quái | ×1,00 | ×0,55 | ×0,32 |
| Máu người chơi | ×1,00 | ×1,35 | ×1,75 |
| Sát thương người chơi | ×1,00 | ×1,25 | ×1,60 |
| Tỷ lệ rơi nguyên liệu | ×1,00 | ×1,40 | ×1,90 |
| Chi phí chế tạo | ×1,00 | ×0,75 | ×0,50 |
| XP nhận được | ×1,00 | ×1,35 | ×1,80 |
| Xu nhận được | ×1,00 | ×1,35 | ×1,80 |
| Tỷ lệ mất xu khi chết | 8% | 0% | 0% |

Chi phí chế tạo làm tròn lên và tối thiểu 1 đơn vị. Đổi độ khó hồi đầy HP, áp dụng ngay cho chỉ số người chơi và các quái sinh ra sau đó; quái đang đứng giữ nguyên máu/sát thương đã sinh. Mặc định lần đầu là **Dễ**.

HP nền 120; mỗi cấp +12 HP tối đa, +2 sát thương nền, +0,5 giáp (làm tròn xuống theo cặp cấp). Lên cấp hồi thêm 35% HP tối đa. XP cần: `60 + (cấp - 1) × 45`.

Giáp cộng HP và giảm sát thương theo công thức `sát thương cuối = làm tròn(sát thương quái × 100 / (100 + giáp × 5))`, tối thiểu 1. Ví dụ 15 giáp giảm còn 57,1% sát thương; 24 giáp còn 45,5%.

## 4. Bốn chế độ và 24 địa danh

Toàn bộ 24 bản ghi zone gốc được nạp từ `data/zones.json`, giữ tên Việt/Anh, loại, bậc và pool quái. Tên trùng trong dữ liệu gốc được thêm số La Mã trên bản đồ (ví dụ Đồng Cỏ I/II/III) để dễ phân biệt.

| Nhóm | Số lượng | Luật chơi |
|---|---:|---|
| Thị trấn | 1 | Pixel Town; không quái; tự hồi khoảng 3,5% HP tối đa mỗi giây; có tài nguyên cơ bản |
| Khám phá | 14 | Quái theo pool của vùng; hạ 8 quái **hoặc** sống tối đa 55 giây thì thủ lĩnh xuất hiện. Hạ thủ lĩnh mở dấu hoàn thành vùng. Tài nguyên sinh lại |
| Đấu trường | 8 | Các đợt quái liên tục theo thời gian; thủ lĩnh xuất hiện ở giây `30 + 5 × bậc`. Hạ thủ lĩnh thắng và hiện bảng thưởng |
| Sinh tồn | 1 | Đồng cỏ, 39 ngày, mỗi ngày 10 giây; quái mạnh dần. Thưởng mốc khi bắt đầu ngày 10/20/30; sống hết ngày 39 nhận thưởng lớn và dấu hoàn thành |

Quái thường mạnh dần theo bậc vùng: HP ×`1 + 0,32 × (bậc - 1)`, sát thương ×`1 + 0,20 × (bậc - 1)`, tốc độ tăng nhẹ, XP/coin cũng tăng. Khám phá sinh tối đa `4 + min(bậc,3) + floor(cấp/3)` quái cùng lúc (tối đa 10). Đấu trường sinh đợt nhóm 1–3 quái, tối đa bảng tương ứng bậc. Sinh tồn tăng dần số lượng và giảm nhịp sinh.

Từ **v0.2.0**, địa hình là **24 Tilemap gốc trích thẳng từ `level1`**. Script `extract_original_maps.py` đọc từng `m_Tiles`, tra sprite qua PPtr, áp `m_TileMatrixArray` (kể cả các phép lật của `BG`) rồi ghép PNG RGBA kích thước gốc vào `assets/extracted/maps/`. `GrassLands1` rộng 120×60 ô (1920×960 px); `Town` 79×26 ô; `Survival` 140×21 ô; `GhostPark` 90×60 ô; các bản đồ còn lại đúng 60×60 ô (960×960 px). Game vẽ nearest ×3,2, camera zoom 1,55 để khung hình tương đương viewport pixel-art gốc khoảng 195×130.

`build_original_terrain_data.py` xuất cùng lúc hai thứ: ảnh gốc trên đĩa và lưới ô `data/terrain.json` (`#` đặc, `.` trống) từ chính các ô có tile. Nhân vật dùng hộp va chạm 36×86,4 đơn vị thế giới, kiểm tra lưới theo từng trục nên đi, nhảy, rơi, lướt và đứng trên mép đều khớp pixel tile. Không có sàn giả `y=500` nữa. Điểm xuất phát được chọn trong vùng không khí liên thông lớn nhất, nơi có ô sàn thật và thông thoáng hai bên; tài nguyên ban đầu chỉ đặt trên các ô sàn thật; quái đi bộ bám bề mặt theo cột. Ba lớp nền `bglayer2bb`, `bglayer1b`, `bglayer3` là ảnh gốc, chỉ nhân sắc độ theo biome. Đây vẫn là trò chơi remake, không phải engine vật lý hay AI nguyên bản của Unity.

## 5. Công thức và tiến trình trang bị

Giá dưới đây là giá gốc ở mức Nguyên bản; nhân hệ số `craft_cost` rồi làm tròn lên ở mức đang chọn.

| Vật phẩm | Công thức gốc | Ghi chú |
|---|---|---|
| Rìu Gỗ / Cuốc Gỗ | 3 Gỗ | Công cụ bậc 1, thu hoạch 10 |
| Kiếm Gỗ | 2 Gỗ + 1 Đá | Đã có sẵn lúc đầu |
| Thuốc đỏ | 2 Hoa nguyệt lam + 1 Táo | Hồi 75 HP |
| Rìu Đồng / Cuốc Đồng | 3 Đồng + 2 Gỗ | Công cụ bậc 2, thu hoạch 14 |
| Trường Kiếm | 4 Đồng + 2 Gỗ | Sát thương 25 |
| Thuốc đỏ lớn | 2 Thuốc đỏ + 3 Hoa | Hồi 170 HP |
| Giáp Da | 3 Da quái vật + 2 Gỗ | +18 HP, 2 giáp |
| Giáp Đồng | 4 Đồng + 2 Da quái vật | +35 HP, 5 giáp |
| Rìu Sắt / Cuốc Sắt | 3 Sắt + 2 Gỗ | Công cụ bậc 3, thu hoạch 18 |
| Hoàng Kim Trường Kiếm | 4 Vàng + 2 Sắt + 2 Phân Carbon | Sát thương 40 |
| Áo giáp sắt | 4 Sắt + 2 Da + 2 Phân Carbon | +60 HP, 9 giáp |
| Thiên Trường Kiếm | 5 Vàng + 3 Sắt + 1 Đá quý | Sát thương 56 |
| Áo Giáp Vàng | 5 Vàng + 2 Sắt + 2 Da + 1 Đá quý | +100 HP, 15 giáp |
| Kiếm Địa Ngục | 5 Sắt + 3 Vàng + 3 Phân Carbon + 2 Đá quý | Sát thương 76, tầm đánh cộng thêm |

Giáp đã sở hữu không chế tạo trùng: nút chuyển **ĐÃ CÓ**. Công thức thiếu nguyên liệu hiện **THIẾU ĐỒ** kèm dấu ✗ và số lượng đang có.

## 6. Mod dữ liệu không cần sửa code

Tất cả bảng nằm trong `data/*.json` (UTF-8). Sửa xong, mở lại game để nạp. Nếu đang dùng bản di động, xuất lại pack hoặc mở project bằng Godot để chạy trực tiếp.

### `items.json`

Khóa là ID vật phẩm. Trường chung: `name`, `kind`, `icon` (tên file trong `assets/original/`), `desc`; tùy loại có `damage`, `heal`, `extra_hp`, `defense`, `tier`, `gather`, `slot`.

- `kind`: `material`, `consumable`, `weapon`, `tool_axe`, `tool_pick`, `armor`.
- `slot`: `weapon`, `axe`, `pick`, `armor` — code chọn trang bị theo slot.
- Giáp dùng `extra_hp`; công cụ dùng `gather`; vũ khí dùng `damage`; thuốc dùng `heal`.

Ví dụ thêm một thanh kiếm mới:

```json
"900_TestBlade": {
  "name": "Kiếm Thử Nghiệm", "kind": "weapon", "slot": "weapon",
  "icon": "Tools-Sword04.png", "desc": "Ví dụ mod.",
  "damage": 33, "tier": 2
}
```

### `recipes.json`

Danh sách phần tử `{ "id", "result", "qty", "cost": { "item_id": so_luong }, "note" }`. Giao diện tự thêm dòng vào bảng chế tạo nếu `result` có trong `items.json`. Ví dụ:

```json
{"id":"test_blade","result":"900_TestBlade","qty":1,"cost":{"copper":3,"wood":2},"note":"Kiếm thử nghiệm."}
```

### `presets.json`

Ba khóa `normal`, `easy`, `relaxed`; mỗi khóa có `name`, `tag`, `desc`, `color` (màu hex), và các hệ số `enemy_hp`, `enemy_damage`, `player_hp`, `player_damage`, `drop_rate`, `craft_cost`, `xp_rate`, `coin_rate`, `coin_loss`. Bạn có thể sửa trực tiếp để tạo “chế độ dễ hơn” mà không cần thêm màn hình.

### `enemies.json`

Mỗi khóa là một mẫu quái: `name`, `frames` (1–2 ảnh), `hp`, `damage`, `speed`, `xp`, `coins` dạng `[min,max]`, `scale`, `flying`, `tint` (mã hex không dấu #), `drop`, `desc`. Pool quái của từng vùng nằm trong `zones.json`; tên khóa xuất hiện trong pool phải tồn tại trong bảng quái. Thủ lĩnh hiện dùng mẫu `boss` và ảnh FBCBoss.

### `zones.json`

24 phần tử, mỗi phần tử giữ `source_zone_id`, `name_vi`, `name_en`, `kind`, `tier`, `palette`, `pool`, `width`, `goal`; ngoài ra `kills_for_boss`, `boss_time` cho khám phá; `boss_time`, `wave_interval` cho đấu trường; `day_duration`, `milestone`, `days_to_win` cho sinh tồn. `palette` nhận một trong các khóa màu trong `scripts/backdrop.gd` như `grass`, `swamp`, `hell`, `ice`, `ruins`, `nightmare`, `forbidden`, `snow`, `tomb`, `ghost`, `dream`, `mushroom`, `fruit`, `candy`, `town`. Từ v0.2.0 kích thước thế giới lấy từ Tilemap gốc (`terrain.json`) chứ không lấy `width` cũ; `width` còn để tham khảo cân bằng dữ liệu.

### `terrain.json`

Do script nghiên cứu sinh tự động, gồm `tile_px: 16`, `by_zone` ánh xạ ID vùng sang tên Tilemap gốc, và `maps` chứa `width`, `height`, `rows` (`#` đất đặc, `.` không khí), `source_path_id`, `spawn`. Muốn đổi cách ánh xạ vùng thì sửa `BY_ZONE` trong `../ps2_research/build_original_terrain_data.py` rồi chạy lại; muốn thay pixel thì chỉnh trực tiếp PNG cùng tên trong `assets/extracted/maps/`.

Muốn thêm vùng: thêm phần tử với `id` duy nhất và `source_zone_id` khác, chọn `palette`/`pool`; bản đồ và bộ đếm sẽ tự có thêm dòng. Không cần sửa code cho vùng mới cùng loại.

## 7. Kiến trúc code

| Tệp | Dòng chính |
|---|---|
| `scripts/game_data.gd` | Nạp và cache JSON |
| `scripts/main.gd` | Trạng thái, công thức, chiến đấu, thưởng, lưu game, toàn bộ UI và overlay |
| `scripts/player.gd` | Input di chuyển, trọng lực, lướt miễn thương, animation, vung vũ khí |
| `scripts/enemy.gd` | Sinh chỉ số quái, AI đuổi/đánh, animation, thanh máu, thưởng |
| `scripts/resource_node.gd` | Tài nguyên có HP, nhấp nháy, hồi sinh, thanh tiến độ |
| `scripts/pickup.gd` | Rơi, nảy, hút về người chơi, cộng túi |
| `scripts/backdrop.gd` | Ba lớp ảnh parallax gốc phủ nền + bảng sắc độ 15 biome |
| `scenes/main.tscn` | Chỉ có một root Node gắn `main.gd`; mọi thứ khác dựng bằng code |

`main.gd` đặt root ở `PROCESS_MODE_ALWAYS` để nhận phím khi tạm dừng; nhóm `Actors` và người chơi ở `PAUSABLE`; HUD/overlay ở `ALWAYS`. Mở C/M/kết quả đặt `get_tree().paused = true`, đóng thì trả lại `false`. Điều này giữ vật lý và AI đứng yên đúng lúc bảng mở.

Hàm `enter_zone(index, announce)` xóa actor cũ, gọi `_activate_original_map()` để nạp texture PNG gốc, dựng lưới va chạm và danh sách sàn, chọn điểm spawn thông thoáng, rồi đặt lại bộ đếm, sinh tài nguyên trên sàn thật và cập nhật HUD. `save_state()` ghi bản JSON nhỏ gồm preset, túi đồ, xu, XP, cấp, tổng hạ gục, dấu hoàn thành, vùng và HP. Tệp lưu không nhúng trong project nên cập nhật game không ghi đè tiến trình.

## 8. Kiểm thử và tái tạo bản chạy

Chạy `run_tests.bat`, hoặc từ PowerShell:

```powershell
$godot = "..\ps2_research\tools\godot\Godot_v4.3-stable_win64_console.exe"
& $godot --headless --path . --script res://tests/smoke_test.gd
& $godot --headless --path . --script res://tests/input_test.gd
& $godot --headless --path . --script res://tests/original_assets_test.gd
```

Kết quả gần nhất trên v0.2.0: **smoke 48/48**, **input 13/13**, **original_assets 14/14**, không lỗi script. `smoke_test.gd` dùng `_on_start_pressed`, `try_player_attack`, `_craft`, `damage_player`, `_travel_to`, `_spawn_boss`… để đi hết luồng thật; `input_test.gd` gửi `InputEventKey` qua `Input.parse_input_event` và kiểm tra vị trí nhân vật, trạng thái nhảy/lướt, hồi máu, đổi preset, mở/đóng bảng. `original_assets_test.gd` kiểm kê 24 map, 24 preview, 2.879 sprite, logo/key art, rồi vào lần lượt cả 24 vùng để kiểm tra texture, lưới va chạm, nhân vật đứng trên sàn, 291 tài nguyên và quái đặt đúng bề mặt Tilemap.

Chụp lại ảnh QA bằng renderer OpenGL thật:

```powershell
& $godot --path . --script res://tests/capture.gd
```

Xuất lại pack di động (runtime đã có trong `build/`):

```powershell
& $godot --headless --path . --export-pack "Windows Desktop" "build/PixelSurvivalGodot.pck"
```

`build/PixelSurvivalGodot.exe` chính là Godot 4.3 stable đổi tên; giữ cạnh tệp `.pck` cùng tên. Khi sửa script/data, chỉ cần xuất lại `.pck`, không phải chép lại engine.

## 9. Phạm vi so với game gốc và hướng phát triển

**Đã có trong bản này:** vòng lặp solo hoàn chỉnh, 24/24 địa danh truy cập được, ba preset, chiến đấu/thu hoạch/chế tạo/lưu game, bốn luật chế độ, thưởng thủ lĩnh và sinh tồn; 24 Tilemap gốc làm cảnh và va chạm, 24 ảnh preview gốc, logo/key art gốc, toàn bộ 2.879 sprite gốc được đóng gói; nhân vật, quái, tài nguyên dùng pixel gốc cùng tỉ lệ ×3,2 với tile.

**Chưa nhằm đạt parity:** game gốc có 999 vật phẩm trong danh sách chính, hàng trăm vũ khí/giáp/mũ/khiên/pet, cây công nghệ rộng, nhiều kỹ năng, trang trí, hệ thống nhiệm vụ/nhà cửa/online. Bản Godot tuyển 27 vật phẩm và 17 công thức để mọi thứ làm được trong thời gian ngắn; 7 mẫu quái thay cho 208 UnitAsset gốc; mọi thủ lĩnh dùng chung mẫu boss; AI chỉ đuổi, bám sàn và đánh cận chiến, chưa có kỹ năng riêng, triệu hồi hay né đòn. **Địa hình và pixel tile đã là gốc**, nhưng nhân vật chính chỉ dùng 4 khung idle gốc làm hoạt ảnh nhẹ; chưa giải mã toàn bộ Animator để nối chuỗi chạy/nhảy/đấm gốc. Chưa có âm thanh, nhạc, pet, cưỡi, nhiều người chơi hay bản mobile. Các thành phần HUD/Bản đồ ngoài ảnh preview và logo vẫn là lớp UI Godot tự bố trí, không phải prefab gốc.

**Thứ tự nâng cấp đề xuất:**

1. Mở rộng `items.json`/`recipes.json` theo từng nhóm trang bị, giữ nguyên code; thêm tab lọc trong xưởng khi danh sách dài.
2. Tách thư viện hành vi quái (bắn xa, lao, triệu hồi, chiêu có báo trước) và gán kỹ năng riêng cho từng thủ lĩnh.
3. Thêm âm thanh gốc đã trích (51 AudioClip có sẵn trong nghiên cứu) và hiệu ứng hạt cho va chạm/nhặt đồ.
4. Nối Animator gốc cho nhân vật/quái và đọc thêm prefab trang trí, spawn point, portal từ `level1` để tăng độ khớp trình diễn; nền và va chạm Tilemap đã có từ v0.2.0.
5. Đóng gói bản web/Android từ cùng project; phần lớn code đã tách khỏi API desktop.

Art sprite gốc trích từ APK thuộc Cowbeans Inc.; project này là bản dựng lại độc lập dùng cho học tập/nghiên cứu và chơi cá nhân.
