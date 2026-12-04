import Foundation

/// Interface languages. English is the default.
enum Language: String, CaseIterable, Codable {
    case en, vi, zh, ja, ko

    var nativeName: String {
        switch self {
        case .en: return "English"
        case .vi: return "Tiếng Việt"
        case .zh: return "简体中文"
        case .ja: return "日本語"
        case .ko: return "한국어"
        }
    }

    var index: Int { Language.allCases.firstIndex(of: self) ?? 0 }
}

/// UI string keys. Every key has one translation per language, in the order of `Language.allCases`:
/// English, Vietnamese, Simplified Chinese, Japanese, Korean.
enum S: CaseIterable {
    case indicativePrices, noSymbolsSelected, chooseSymbols, addSymbol, importSource, openSourceFolder
    case editSettings, launchAtLogin, quit, positionsHeader, language
    case fetching, stale, seconds, minutes
    case midPrice, lastTrade, change, versus, noReference, sourceLine, fetchingNamed, removeSymbol
    case refPreviousClose, ref24h, refSource, refRecorded
    case kindSpot, kindPerpetual, kindFutures, kindIndex, kindStock
    case speechFetching, speechUp, speechDown, speechStale
    case addTitle, addInfo, addPlaceholder, addButton, cancelButton, addFailed
    case importPanel, importConfirmTitle, importConfirmBody, importButton, importDone, importFailed
    case invalidProviderFile, providerNameConflict
    case launchAtLoginError, providerError, issueMetaFailed, issueDuplicate
    case providerSwissquote, providerYahoo

    static let table: [S: [String]] = [
        .indicativePrices: ["Indicative prices", "Giá tham khảo", "参考价格", "参考価格", "참고 가격"],
        .noSymbolsSelected: ["No symbols selected", "Chưa chọn mã theo dõi", "尚未选择代码", "銘柄が選択されていません", "선택한 종목이 없습니다"],
        .chooseSymbols: ["Choose symbols", "Chọn mã", "选择代码", "銘柄を選択", "종목 선택"],
        .addSymbol: ["Add symbol…", "Thêm mã…", "添加代码…", "銘柄を追加…", "종목 추가…"],
        .importSource: ["Import data source…", "Nhập nguồn dữ liệu…", "导入数据源…", "データソースを読み込む…", "데이터 소스 가져오기…"],
        .openSourceFolder: ["Open data source folder", "Mở thư mục nguồn dữ liệu", "打开数据源文件夹", "データソースのフォルダを開く", "데이터 소스 폴더 열기"],
        .editSettings: ["Edit settings (positions, symbols)", "Sửa cấu hình (vị thế, mã)", "编辑设置（持仓、代码）", "設定を編集（ポジション、銘柄）", "설정 편집 (포지션, 종목)"],
        .launchAtLogin: ["Launch at login", "Mở cùng máy", "登录时启动", "ログイン時に起動", "로그인 시 실행"],
        .quit: ["Quit", "Thoát", "退出", "終了", "종료"],
        .positionsHeader: ["Positions · estimated P/L", "Vị thế · P/L ước tính", "持仓 · 预估盈亏", "ポジション · 概算損益", "포지션 · 예상 손익"],
        .language: ["Language", "Ngôn ngữ", "语言", "言語", "언어"],
        .fetching: ["Fetching price…", "Đang lấy giá…", "正在获取价格…", "価格を取得中…", "가격을 가져오는 중…"],
        .stale: ["Stale · %1$@", "Giá cũ · %1$@", "价格过期 · %1$@", "古い価格 · %1$@", "오래된 가격 · %1$@"],
        .seconds: ["%1$d s", "%1$d giây", "%1$d 秒", "%1$d 秒", "%1$d초"],
        .minutes: ["%1$d min", "%1$d phút", "%1$d 分钟", "%1$d 分", "%1$d분"],
        .midPrice: ["Mid of bid/ask", "Giá giữa bid/ask", "买卖中间价", "売買気配の仲値", "매수/매도 호가 중간값"],
        .lastTrade: ["Last trade price", "Giá khớp gần nhất", "最新成交价", "直近の約定価格", "최근 체결가"],
        .change: ["Change %1$@ (%2$@)", "Thay đổi %1$@ (%2$@)", "涨跌 %1$@（%2$@）", "変動 %1$@（%2$@）", "변동 %1$@ (%2$@)"],
        .versus: ["Versus: %1$@", "So với: %1$@", "对比：%1$@", "比較基準：%1$@", "비교 기준: %1$@"],
        .noReference: ["No reference yet", "Chưa có mốc để so sánh", "暂无对比基准", "比較基準がまだありません", "아직 비교 기준이 없습니다"],
        .sourceLine: ["Source %1$@ · Received at %2$@", "Nguồn %1$@ · Nhận lúc %2$@", "来源 %1$@ · 接收于 %2$@", "提供元 %1$@ · 受信 %2$@", "출처 %1$@ · 수신 %2$@"],
        .fetchingNamed: ["Fetching %1$@ price…", "Đang lấy giá %1$@…", "正在获取%1$@价格…", "%1$@の価格を取得中…", "%1$@ 가격을 가져오는 중…"],
        .removeSymbol: ["Remove symbol", "Bỏ mã này", "移除此代码", "この銘柄を削除", "이 종목 제거"],
        .refPreviousClose: ["Previous close", "Đóng cửa trước", "前收盘价", "前日終値", "전일 종가"],
        .ref24h: ["24-hour reference", "Mốc 24 giờ", "24小时基准", "24時間基準", "24시간 기준"],
        .refSource: ["Reference from the source", "Mốc do nguồn cung cấp", "数据源提供的基准", "データ提供元の基準", "데이터 제공처 기준"],
        .refRecorded: ["Recorded at %1$@", "Mốc ghi nhận lúc %1$@", "记录于 %1$@", "%1$@ に記録", "%1$@에 기록됨"],
        .kindSpot: ["Spot", "Giao ngay", "现货", "現物", "현물"],
        .kindPerpetual: ["Perpetual", "Vĩnh cửu", "永续合约", "無期限先物", "무기한 선물"],
        .kindFutures: ["Futures", "Hợp đồng tương lai", "期货", "先物", "선물"],
        .kindIndex: ["Index", "Chỉ số", "指数", "指数", "지수"],
        .kindStock: ["Stock", "Cổ phiếu", "股票", "株式", "주식"],
        .speechFetching: ["%1$@, fetching price", "%1$@, đang lấy giá", "%1$@，正在获取价格", "%1$@、価格を取得中", "%1$@, 가격을 가져오는 중"],
        .speechUp: ["up %1$@ versus %2$@", "tăng %1$@ so với %2$@", "上涨 %1$@，对比 %2$@", "%1$@ 上昇（%2$@比）", "%1$@ 상승 (%2$@ 대비)"],
        .speechDown: ["down %1$@ versus %2$@", "giảm %1$@ so với %2$@", "下跌 %1$@，对比 %2$@", "%1$@ 下落（%2$@比）", "%1$@ 하락 (%2$@ 대비)"],
        .speechStale: ["stale price, %1$@", "giá cũ %1$@", "价格过期 %1$@", "古い価格 %1$@", "오래된 가격 %1$@"],
        .addTitle: ["Add symbol", "Thêm mã", "添加代码", "銘柄を追加", "종목 추가"],
        .addInfo: ["Choose a source and enter a symbol (for example AAPL, ETHUSDT, XAU/USD).",
                   "Chọn nguồn và nhập mã (ví dụ AAPL, ETHUSDT, XAU/USD).",
                   "选择数据源并输入代码（例如 AAPL、ETHUSDT、XAU/USD）。",
                   "データソースを選び、銘柄コードを入力してください（例: AAPL、ETHUSDT、XAU/USD）。",
                   "데이터 소스를 선택하고 종목 코드를 입력하세요 (예: AAPL, ETHUSDT, XAU/USD)."],
        .addPlaceholder: ["Symbol", "Mã", "代码", "銘柄コード", "종목 코드"],
        .addButton: ["Add", "Thêm", "添加", "追加", "추가"],
        .cancelButton: ["Cancel", "Huỷ", "取消", "キャンセル", "취소"],
        .addFailed: ["Could not get a price for '%1$@' from %2$@. Check the symbol and the source.",
                     "Không lấy được giá cho '%1$@' từ %2$@. Kiểm tra lại mã hoặc nguồn.",
                     "无法从 %2$@ 获取 '%1$@' 的价格。请检查代码和数据源。",
                     "%2$@ から '%1$@' の価格を取得できませんでした。銘柄コードとデータソースを確認してください。",
                     "%2$@에서 '%1$@' 가격을 가져오지 못했습니다. 종목 코드와 데이터 소스를 확인하세요."],
        .importPanel: ["Choose a data source file (a program that supports `meta` and `fetch`)",
                       "Chọn file nguồn dữ liệu (chương trình hỗ trợ `meta` và `fetch`)",
                       "选择数据源文件（支持 `meta` 和 `fetch` 的程序）",
                       "データソースのファイルを選択（`meta` と `fetch` に対応するプログラム）",
                       "데이터 소스 파일 선택 (`meta`와 `fetch`를 지원하는 프로그램)"],
        .importConfirmTitle: ["Import data source?", "Nhập nguồn dữ liệu?", "导入数据源？", "データソースを読み込みますか？", "데이터 소스를 가져올까요?"],
        .importConfirmBody: ["This file will run as a program on your Mac. Only import files you trust.",
                             "File này sẽ được chạy như một chương trình trên máy bạn. Chỉ nhập file bạn tin tưởng.",
                             "此文件将作为程序在你的 Mac 上运行。请只导入你信任的文件。",
                             "このファイルはMac上でプログラムとして実行されます。信頼できるファイルのみ読み込んでください。",
                             "이 파일은 Mac에서 프로그램으로 실행됩니다. 신뢰할 수 있는 파일만 가져오세요."],
        .importButton: ["Import", "Nhập", "导入", "読み込む", "가져오기"],
        .importDone: ["Data source imported. Open Choose symbols to enable its symbols.",
                      "Đã nhập nguồn dữ liệu. Vào Chọn mã để bật các mã của nguồn này.",
                      "数据源已导入。请在“选择代码”中启用它的代码。",
                      "データソースを読み込みました。「銘柄を選択」でこのソースの銘柄を有効にしてください。",
                      "데이터 소스를 가져왔습니다. '종목 선택'에서 이 소스의 종목을 켜세요."],
        .importFailed: ["Could not import: %1$@", "Không nhập được: %1$@", "无法导入：%1$@", "読み込めませんでした: %1$@", "가져오지 못했습니다: %1$@"],
        .invalidProviderFile: ["Invalid file: running `meta` must print JSON with a name field.",
                               "File không hợp lệ: chạy `meta` phải in ra JSON có trường name.",
                               "文件无效：运行 `meta` 必须输出带有 name 字段的 JSON。",
                               "無効なファイル: `meta` を実行すると name フィールドを含む JSON を出力する必要があります。",
                               "잘못된 파일: `meta`를 실행하면 name 필드가 있는 JSON을 출력해야 합니다."],
        .providerNameConflict: ["The name '%1$@' conflicts with a built-in source.",
                                "Tên '%1$@' trùng với nguồn có sẵn.",
                                "名称 '%1$@' 与内置数据源冲突。",
                                "名前 '%1$@' は組み込みのデータソースと重複しています。",
                                "이름 '%1$@'이(가) 기본 제공 소스와 겹칩니다."],
        .launchAtLoginError: ["Could not change launch at login: %1$@", "Không đổi được chế độ mở cùng máy: %1$@",
                              "无法更改登录时启动设置：%1$@", "ログイン時の起動設定を変更できませんでした: %1$@", "로그인 시 실행 설정을 변경하지 못했습니다: %1$@"],
        .providerError: ["Source error: %1$@", "Nguồn lỗi: %1$@", "数据源错误：%1$@", "データソースのエラー: %1$@", "데이터 소스 오류: %1$@"],
        .issueMetaFailed: ["%1$@: could not run `meta`", "%1$@: không chạy được `meta`", "%1$@：无法运行 `meta`", "%1$@: `meta` を実行できません", "%1$@: `meta`를 실행할 수 없습니다"],
        .issueDuplicate: ["%1$@: name '%2$@' is duplicated", "%1$@: tên '%2$@' bị trùng", "%1$@：名称 '%2$@' 重复", "%1$@: 名前 '%2$@' が重複しています", "%1$@: 이름 '%2$@'이(가) 중복됩니다"],
        .providerSwissquote: ["Swissquote (metals, forex)", "Swissquote (kim loại, forex)", "Swissquote（贵金属、外汇）", "Swissquote（貴金属・為替）", "Swissquote (귀금속, 외환)"],
        .providerYahoo: ["Yahoo Finance (stocks, commodities)", "Yahoo Finance (cổ phiếu, hàng hoá)", "Yahoo Finance（股票、大宗商品）", "Yahoo Finance（株式・商品）", "Yahoo Finance (주식, 원자재)"],
    ]
}

/// Names of the built-in instruments, per language. Keyed by "provider:code".
enum PresetNames {
    static let table: [String: [String]] = [
        "swissquote:XAU/USD": ["Gold", "Vàng", "黄金", "金", "금"],
        "swissquote:XAG/USD": ["Silver", "Bạc", "白银", "銀", "은"],
        "swissquote:XPT/USD": ["Platinum", "Bạch kim", "铂金", "プラチナ", "백금"],
        "swissquote:EUR/USD": ["Euro/USD", "Euro/USD", "欧元/美元", "ユーロ/米ドル", "유로/달러"],
        "swissquote:GBP/USD": ["Pound/USD", "Bảng Anh/USD", "英镑/美元", "英ポンド/米ドル", "파운드/달러"],
        "swissquote:USD/JPY": ["USD/Yen", "USD/Yên", "美元/日元", "米ドル/円", "달러/엔"],
        "binance:BTCUSDT": ["Bitcoin", "Bitcoin", "比特币", "ビットコイン", "비트코인"],
        "binance:ETHUSDT": ["Ethereum", "Ethereum", "以太坊", "イーサリアム", "이더리움"],
        "binance:SOLUSDT": ["Solana", "Solana", "Solana", "ソラナ", "솔라나"],
        "binancefut:XAUUSDT": ["Gold (perpetual)", "Vàng (hợp đồng vĩnh cửu)", "黄金（永续合约）", "金（無期限先物）", "금 (무기한 선물)"],
        "binancefut:XAGUSDT": ["Silver (perpetual)", "Bạc (hợp đồng vĩnh cửu)", "白银（永续合约）", "銀（無期限先物）", "은 (무기한 선물)"],
        "binancefut:BTCUSDT": ["Bitcoin (futures)", "Bitcoin (futures)", "比特币（合约）", "ビットコイン（先物）", "비트코인 (선물)"],
        "binancefut:ETHUSDT": ["Ethereum (futures)", "Ethereum (futures)", "以太坊（合约）", "イーサリアム（先物）", "이더리움 (선물)"],
        "yahoo:GC=F": ["Gold COMEX", "Vàng COMEX", "COMEX 黄金", "COMEX金", "COMEX 금"],
        "yahoo:CL=F": ["WTI crude oil", "Dầu WTI", "WTI 原油", "WTI原油", "WTI 원유"],
        "yahoo:^GSPC": ["S&P 500", "S&P 500", "标普500", "S&P 500", "S&P 500"],
        "yahoo:AAPL": ["Apple", "Apple", "苹果", "アップル", "애플"],
        "yahoo:NVDA": ["Nvidia", "Nvidia", "英伟达", "エヌビディア", "엔비디아"],
    ]
}

/// Looks up strings for the language chosen in the app (kept in sync by `Engine`).
@MainActor
enum L10n {
    static var current: Language = .en

    static func tr(_ key: S, _ arguments: CVarArg...) -> String {
        let row = S.table[key]
        let template = row?[current.index] ?? row?.first ?? ""
        return arguments.isEmpty ? template : String(format: template, arguments: arguments)
    }

    static func presetName(providerName: String, preset: Preset) -> String {
        PresetNames.table["\(providerName):\(preset.code)"]?[current.index] ?? preset.name
    }

    static func providerTitle(_ provider: Provider) -> String {
        switch provider.name {
        case "swissquote": return tr(.providerSwissquote)
        case "yahoo": return tr(.providerYahoo)
        default: return provider.title
        }
    }

    /// Built-in instrument kinds are stored as keys; anything else (from imported sources) is shown as is.
    static func kind(_ raw: String) -> String {
        switch raw {
        case "spot": return tr(.kindSpot)
        case "perpetual": return tr(.kindPerpetual)
        case "futures": return tr(.kindFutures)
        case "index": return tr(.kindIndex)
        case "stock": return tr(.kindStock)
        default: return raw
        }
    }
}
