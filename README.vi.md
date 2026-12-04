<div align="center">

<img src="docs/icon.png" alt="Icon Tickbar" width="96">

# Tickbar

**Giá vàng, bạc, crypto và cổ phiếu chạy trực tiếp trên menu bar của Mac. Cập nhật liên tục, không cần bấm làm mới.**

[English](README.md)

<img src="docs/vi/menubar.png" alt="Tiêu đề Tickbar trên menu bar macOS" width="266">
<br>
<img src="docs/vi/dropdown.png" alt="Menu thả xuống của Tickbar với vàng, bạc và Bitcoin" width="390">

</div>

## Vấn đề

Bạn muốn biết vàng hay Bitcoin đang chạy thế nào ngay lúc này. Bạn mở một tab trình duyệt, chờ trang đầy quảng cáo tải xong, đọc một con số đã cũ và mất mạch đang làm.

Các app giá trên menu bar thì có, nhưng phần lớn làm mới 30–60 giây một lần, buộc bạn vào một nhà cung cấp dữ liệu, hoặc đòi đăng ký tài khoản và API key trước khi cho xem một con số.

## Giải pháp

Tickbar đặt những mã bạn quan tâm lên menu bar và cập nhật liên tục.

- **Stream khi có thể.** Giá Binance về qua WebSocket, từng tick. Nguồn chỉ có HTTP thì lấy mỗi giây.
- **Không cần cài đặt gì.** Không tài khoản, không API key. Miễn phí, mã nguồn mở.
- **Tự chọn mã.** Tick một mã trong menu là nó hiện lên thanh. Gõ mã bất kỳ để thêm.
- **Không phụ thuộc một nguồn.** Giá lấy từ nhiều nguồn độc lập, và bạn có thể gắn nguồn riêng bằng một script nhỏ.
- **Native, nhẹ.** App Swift thuần, không Electron, không icon dưới Dock.

- **Gọn gàng.** Thanh hiển thị số mã vừa trong khoảng 260 pt và gộp phần còn lại thành `+N`, nên không đẩy các icon khác của bạn ra khỏi menu bar.

<div align="center">
<img src="docs/vi/pick-symbols.png" alt="Chọn mã từ Swissquote, Binance và Yahoo Finance" width="560">
</div>

### Con số đáng tin

Một con số không kèm ngữ cảnh rất dễ đọc nhầm, nên mỗi hàng đều nói rõ nó là gì:

- **Phần trăm so với mốc nào.** Mở một hàng sẽ thấy mốc so sánh: `Đóng cửa trước`, `Mốc 24 giờ`, hoặc `Mốc ghi nhận lúc 13:28` (giá đầu tiên Tickbar ghi lại, dùng khi nguồn không cung cấp mốc). Chưa có mốc thì ẩn mức thay đổi.
- **Loại công cụ.** Mỗi hàng ghi `Giao ngay` hoặc `Vĩnh cửu`, để `XAU` và `XAU-F` không bị nhầm.
- **Giá giữa hay giá khớp.** `Giá giữa bid/ask` là điểm giữa của báo giá, `Giá khớp gần nhất` là giá của lệnh khớp cuối.
- **Giá có cũ không.** Dấu `!` hiện cạnh giá và hàng ghi `Giá cũ · 48 giây` khi dữ liệu ngừng về.

<div align="center">
<img src="docs/vi/row-detail.png" alt="Một hàng được mở ra để xem bid/ask, thay đổi, mốc so sánh và nguồn" width="640">
</div>

## Cài nhanh

Tickbar được build ngay trên máy bạn nên không cần tài khoản Apple Developer và không bị macOS cảnh báo.

```bash
curl -fsSL https://raw.githubusercontent.com/thanh-tan-mit/tickbar/main/install.sh | bash
```

Cần có git và Swift (`xcode-select --install` cài cả hai). Muốn đọc script trước thì nó chỉ clone repo này, chạy `build_app.sh` rồi mở app.

Hoặc làm tay:

```bash
git clone https://github.com/thanh-tan-mit/tickbar.git
cd tickbar
./build_app.sh        # build và cài vào ~/Applications/Tickbar.app
open ~/Applications/Tickbar.app
```

Gỡ cài đặt: xoá `~/Applications/Tickbar.app` và `~/Library/Application Support/Tickbar`.

## Giá lấy từ đâu

| Nguồn | Mã | Cách cập nhật |
| --- | --- | --- |
| Binance Spot | BTC, ETH, SOL, hoặc cặp spot bất kỳ | WebSocket (từng tick) |
| Binance Futures | Vàng, bạc hợp đồng vĩnh cửu, BTC, ETH | WebSocket (từng tick) |
| Swissquote | Vàng spot, bạc, bạch kim, các cặp forex lớn | HTTP, mỗi 1 giây |
| Yahoo Finance | Cổ phiếu, chỉ số, hợp đồng hàng hoá | HTTP, mỗi 5 giây |

Những điều cần biết trước khi dựa vào các con số:

- **Vàng spot được lấy mỗi giây, không phải stream.** Mình chưa tìm được WebSocket miễn phí cho XAU/USD spot. Vàng stream trên Binance Futures là hợp đồng vĩnh cửu và có thể lệch spot vài đô. Thanh hiển thị nhãn `XAU-F` để không bị nhầm.
- **Đây là endpoint công khai, không phải dữ liệu thị trường có giấy phép.** Chúng có thể đổi, giới hạn tốc độ hoặc biến mất mà không báo trước. Hãy đọc điều khoản của từng nguồn trước khi dùng cho mục đích ngoài cá nhân.
- **Giá chỉ mang tính tham khảo.** Tickbar là bảng giá, không phải nền tảng giao dịch, và không phải lời khuyên đầu tư.

## Theo dõi vị thế

Mở **Sửa cấu hình** trong menu (hoặc sửa `~/Library/Application Support/Tickbar/config.json`) rồi thêm vị thế:

```json
{
  "language": "vi",
  "selected": ["swissquote:XAU/USD"],
  "positions": [
    { "symbol": "swissquote:XAU/USD", "side": "buy", "lots": 0.01, "entry": 3650.0, "contract": 100 }
  ]
}
```

Lãi lỗ = `(giá − giá vào) × lots × contract` với lệnh buy (ngược lại với sell), dùng bid hoặc ask nếu nguồn có. Kết quả chỉ là ước tính từ giá công khai nên sẽ không khớp từng cent với sàn của bạn.

## Thêm nguồn dữ liệu riêng

Một nguồn dữ liệu là một file chạy được, trả lời hai lệnh. Dùng **Nhập nguồn dữ liệu…** trong menu, hoặc thả file vào `~/Library/Application Support/Tickbar/providers/`. File mẫu được tạo sẵn ở đó khi mở app lần đầu.

```bash
./mysource meta            # in {"name": "mysource", "title": "Nguồn của tôi", "interval": 1,
                           #     "presets": [{"code": "VNM", "name": "Vinamilk", "short": "VNM"}]}
./mysource fetch VNM FPT   # in {"VNM": {"price": 61.2, "bid": 61.1, "ask": 61.3, "prev": 60.8}}
```

`bid`, `ask`, `prev` là tuỳ chọn. Mã nào không có giá thì bỏ qua, đừng trả giá bịa.

**Nguồn nhập vào chạy như một chương trình bình thường trên máy bạn.** Chỉ nhập file bạn tin tưởng.

## So sánh với các app tương tự

Đã có nhiều app giá trên menu bar miễn phí, một số đầy đủ hơn (ví dụ StockDock và PriceBar có cảnh báo giá). Điểm riêng của Tickbar là **vàng, bạc, forex spot có bid/ask cạnh giá crypto stream, trên cùng một thanh, và tự gắn được nguồn dữ liệu riêng**. Hiện chưa có cảnh báo giá và biểu đồ. Xem [nghiên cứu đối thủ](docs/COMPETITORS.md) để biết so sánh đầy đủ và lộ trình đề xuất.

## Ngôn ngữ

Giao diện mặc định là tiếng Anh. Mở menu và chọn **Ngôn ngữ** (Language) để đổi giữa English, Tiếng Việt, 简体中文, 日本語 và 한국어. Lựa chọn được ghi nhớ; tên công cụ, nhãn, hộp thoại và mô tả cho VoiceOver đều đổi theo.

<div align="center">
<img src="docs/lang/zh.png" alt="Tickbar tiếng Trung" width="240">
<img src="docs/lang/ja.png" alt="Tickbar tiếng Nhật" width="240">
<img src="docs/lang/ko.png" alt="Tickbar tiếng Hàn" width="240">
</div>

Muốn thêm ngôn ngữ, thêm một cột vào các bảng trong [`Sources/Tickbar/L10n.swift`](Sources/Tickbar/L10n.swift) rồi chạy `Tools/run_checks.sh`; script sẽ báo lỗi nếu thiếu chuỗi hoặc sai chỗ điền `%@`.

## Yêu cầu và tình trạng

- macOS 13 trở lên. Build và thử trên macOS 26, chip Apple silicon; chưa thử trên Mac Intel và macOS 13–15.
- Mục "Mở cùng máy" dùng `SMAppService` nhưng chưa được thử trên bản cài mới hoàn toàn.
- Bản dịch do dự án tự viết, chưa được người bản ngữ rà soát. Rất hoan nghênh góp ý chỉnh sửa.

## Câu hỏi thường gặp

**Sao không có trên App Store?**
App Store bắt buộc sandbox, thứ chặn tính năng nguồn dữ liệu tự thêm, và cần tài khoản nhà phát triển trả phí. Tự build thì miễn phí và giữ được tính năng đó.

**Sao có dấu `!` sau giá?**
Đã quá 15 giây (hoặc ba chu kỳ lấy giá, tuỳ cái nào dài hơn) chưa có dữ liệu mới, nên con số có thể đã cũ. Hàng sẽ cho biết giá cũ bao lâu.

**Cài đặt của mình ở đâu?**
`~/Library/Application Support/Tickbar/config.json`. Lịch sử giá ngắn dùng cho chỉ báo tăng giảm nằm cạnh đó.

## Giấy phép

[MIT](LICENSE)
