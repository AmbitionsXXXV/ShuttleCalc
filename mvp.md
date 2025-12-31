# ShuttleCalc MVP 文档

## 1. MVP 文档：ShuttleCalc（iOS 26 优先）

### 1.1 产品一句话

像系统翻译一样的“穿梭框”输入/输出界面：用户输入一行文本，App 自动识别为**数学计算 / 时区时间转换 / 汇率换算**并即时给出结果；体验上对齐 Raycast 的“输入即答案”。

### 1.2 目标用户

* 需要快速计算、跨时区沟通、查看汇率换算的用户（偏效率工具）

### 1.3 平台与范围

* 平台：iPhone
* 最低支持：**iOS 26**（MVP 直接以 iOS 26 为 Deployment Target）
* UI：SwiftUI
* 并发：Swift Concurrency（`async/await`）
* 状态：Observation（`@Observable`）
* 网络：`URLSession`
* 缓存：MVP 推荐“文件/`UserDefaults` 简单缓存”（后续可迁移 SwiftData）

---

## 2) MVP 功能范围

### 2.1 必做（In Scope）

* 单页主界面：穿梭框（输入卡片 + 输出卡片）
* 输入实时解析（带 300ms debounce）
* 数学计算（四则 + 括号 + 幂 `^` + 百分号 `%` 的 MVP 规则）
* 时区转换：
  * `now to <TZ>`
  * `HH:mm to <TZ>`
  * `h:mm AM/PM to <TZ>`
* 汇率换算：
  * `$100 to CNY`
  * `100 USD to CNY`
  * 支持常见符号 `$ ¥ € £` 与代码 `USD CNY EUR JPY GBP`
  * 汇率获取 + 缓存 + 失败降级（断网可用缓存）
* 结果复制（按钮/长按菜单二选一即可，MVP 用按钮最省事）
* 错误态（无法识别/无法获取汇率/解析失败）

### 2.2 不做（Out of Scope）

* 复杂自然语言时间（如“下下周三下午三点半”）
* 一次输入输出多个货币结果
* 语音输入 / OCR
* “组合表达式链”（比如先算数学再换汇的 DSL）
* 历史记录/收藏（可作为下一阶段）

---

## 3) 核心体验与交互规范（UX）

### 3.1 主界面结构

* 顶部：标题 + 可选设置入口
* 中部：穿梭框
  * 输入卡片：TextField（单行即可）
  * 输出卡片：大号结果 + 小号说明（类型标签/汇率/时区/更新时间）
* 底部：操作区（至少：清空、复制）

### 3.2 实时性规则

* 输入改变后：debounce 300ms
* 本地计算（数学/时区）应在 100ms 内出结果（一般可达）
* 汇率：先显示“加载中”，成功后刷新；失败显示错误或缓存提示

### 3.3 结果展示规范

* 主结果：大字号（例如 `¥726.50` / `06:02 UTC` / `110`）
* 副标题：  
  * 数学：可显示规范化表达式（可选）  
  * 时区：显示源/目标时区、日期（跨天必须显示日期）  
  * 汇率：显示 `1 USD = 7.265 CNY` + 更新时间（或“缓存”标记）

---

## 4) 输入解析与识别规则（MVP 规格）

### 4.1 识别策略（打分制）

每个引擎对输入给出候选结果：

* `confidence: Double`（0...1）
* `kind: ResultKind`（math / timezone / currency / unknown）
* `viewState: ResultViewState`（用于 UI 展示）

UI 选择 `confidence` 最高者作为主结果（MVP 先不展示次结果，但保留结构）。

### 4.2 数学（Math）支持

* 允许字符：数字、空格、`+ - * / ( ) . ^ %`
* 幂：`a^b`
* 百分号 MVP 规则：
  * `A + B%` 解释为 \(A + A \times B/100\)
  * `A - B%` 解释为 \(A - A \times B/100\)
  * 仅 `B%` 解释为 \(B/100\)

### 4.3 时区（TimeZone）支持

* 时间输入：
  * `now`
  * `HH:mm`（24 小时）
  * `h:mm AM/PM`
* 目标时区：
  * `to UTC|GMT|JST|CST|PST|EST`（MVP 常用缩写）
  * `to Asia/Shanghai`（IANA）
  * 中文别名（MVP 少量映射）：北京、上海、东京、纽约、伦敦

### 4.4 汇率（Currency）支持

* 金额识别：
  * 符号：`$100`、`¥100`、`€100`、`£100`
  * 代码：`100 USD`、`100 CNY`
* 目标币种：
  * `to USD|CNY|EUR|JPY|GBP`
* 默认规则：
  * 未写 `to XXX`：默认目标币为 `CNY`（可跟随系统地区作为后续迭代）

---

## 5) 数据与服务（汇率）

### 5.1 汇率服务接口

* 输入：base（源币）、quote（目标币）
* 输出：rate（Double）、fetchedAt（Date）、source（字符串标识，可选）

### 5.2 缓存策略（MVP）

* Key：`rate_<BASE>_<QUOTE>`
* Value：`rate` + `fetchedAt`
* TTL：12 小时
* 降级：
  * 网络失败 + 有缓存（未过期或即使过期也可提示“过期缓存”）：显示缓存结果并标记
  * 网络失败 + 无缓存：显示错误

---

## 6) 工程结构与文件清单（MVP 可直接创建）

```text
ShuttleCalc/
    App/
        ShuttleCalcApp.swift
    UI/
        Screens/
            MainView.swift
        Components/
            ShuttleBoxView.swift
            InputCardView.swift
            ResultCardView.swift
            ActionBarView.swift
    Core/
        Models/
            ResultKind.swift
            ResultViewState.swift
            CandidateResult.swift
        Parsing/
            InputParser.swift
            Patterns.swift
            TokenUtils.swift
        Engines/
            Engine.swift
            MathEngine.swift
            TimeZoneEngine.swift
            CurrencyEngine.swift
    Services/
        ExchangeRateService.swift
        ExchangeRateAPIClient.swift
        RateCacheStore.swift
    Utilities/
        Formatters.swift
        TimeZoneMappings.swift
    Tests/
        MathEngineTests.swift
        TimeZoneEngineTests.swift
        CurrencyEngineTests.swift
        InputParserTests.swift
```

---

## 7) 核心协议与数据模型（直接可用的 Swift 代码骨架）

### 7.1 Models

```swift
import Foundation

enum ResultKind: String {
    case math
    case timezone
    case currency
    case unknown
}

struct ResultViewState: Equatable {
    var kind: ResultKind
    var title: String
    var subtitle: String?
    var confidence: Double
    var isLoading: Bool
    var isFromCache: Bool
    var copyPayload: String?
}

struct CandidateResult: Equatable {
    var kind: ResultKind
    var confidence: Double
    var viewState: ResultViewState
}
```

### 7.2 Engine 协议

```swift
import Foundation

protocol Engine {
    var kind: ResultKind { get }
    func evaluate(_ input: String) async -> CandidateResult?
}
```

---

## 8) 解析器与编排（Orchestrator）

### 8.1 InputParser（负责同时跑多个引擎并选主结果）

```swift
import Foundation

final class InputParser {
    private let engines: [Engine]

    init(engines: [Engine]) {
        self.engines = engines
    }

    func parse(_ input: String) async -> ResultViewState {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ResultViewState(
                kind: .unknown,
                title: "输入内容以开始",
                subtitle: "例如： (1+2)*3  /  now to UTC  /  100 USD to CNY",
                confidence: 0,
                isLoading: false,
                isFromCache: false,
                copyPayload: nil
            )
        }

        let candidates = await withTaskGroup(of: CandidateResult?.self) { group in
            for engine in engines {
                group.addTask {
                    await engine.evaluate(trimmed)
                }
            }
            var results: [CandidateResult] = []
            for await item in group {
                if let item {
                    results.append(item)
                }
            }
            return results
        }

        if let best = candidates.max(by: { $0.confidence < $1.confidence }) {
            return best.viewState
        }

        return ResultViewState(
            kind: .unknown,
            title: "未识别输入",
            subtitle: "试试： 2^10  /  14:02 to JST  /  $100 to CNY",
            confidence: 0,
            isLoading: false,
            isFromCache: false,
            copyPayload: nil
        )
    }
}
```

---

## 9) SwiftUI 关键页面骨架（MVP）

### 9.1 ViewModel（Observation）

```swift
import Foundation
import Observation

@Observable
final class MainViewModel {
    var inputText: String = ""
    var result: ResultViewState = ResultViewState(
        kind: .unknown,
        title: "输入内容以开始",
        subtitle: "例如： (1+2)*3  /  now to UTC  /  100 USD to CNY",
        confidence: 0,
        isLoading: false,
        isFromCache: false,
        copyPayload: nil
    )

    private let parser: InputParser
    private var parseTask: Task<Void, Never>?

    init(parser: InputParser) {
        self.parser = parser
    }

    func onInputChanged(_ newValue: String) {
        parseTask?.cancel()
        parseTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 300_000_000)
            guard let self, !Task.isCancelled else { return }
            let viewState = await self.parser.parse(newValue)
            await MainActor.run {
                self.result = viewState
            }
        }
    }

    func copyResult() {
        guard let payload = result.copyPayload ?? result.title as String? else { return }
        UIPasteboard.general.string = payload
    }

    func clear() {
        inputText = ""
        onInputChanged("")
    }
}
```

### 9.2 MainView

```swift
import SwiftUI

struct MainView: View {
    @State private var vm: MainViewModel

    init(vm: MainViewModel) {
        _vm = State(initialValue: vm)
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("ShuttleCalc")
                .font(.title.bold())
                .frame(maxWidth: .infinity, alignment: .leading)

            ShuttleBoxView(
                inputText: $vm.inputText,
                result: vm.result,
                onInputChanged: { vm.onInputChanged($0) }
            )

            ActionBarView(
                onClear: { vm.clear() },
                onCopy: { vm.copyResult() }
            )

            Spacer()
        }
        .padding(16)
    }
}
```

### 9.3 ShuttleBoxView / ResultCardView

```swift
import SwiftUI

struct ShuttleBoxView: View {
    @Binding var inputText: String
    let result: ResultViewState
    let onInputChanged: (String) -> Void

    var body: some View {
        VStack(spacing: 12) {
            InputCardView(text: $inputText, onChanged: onInputChanged)
            ResultCardView(state: result)
        }
        .padding(12)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct InputCardView: View {
    @Binding var text: String
    let onChanged: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Input")
                .font(.caption)
                .foregroundStyle(.secondary)

            TextField("Enter text", text: $text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.title3)
                .onChange(of: text) { _, newValue in
                    onChanged(newValue)
                }
        }
        .padding(12)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct ResultCardView: View {
    let state: ResultViewState

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(state.kind.rawValue.uppercased())
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                if state.isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }

            Text(state.title)
                .font(.title2.bold())
                .textSelection(.enabled)

            if let subtitle = state.subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
            }

            if state.isFromCache {
                Text("使用缓存结果")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
```

### 9.4 ActionBarView

```swift
import SwiftUI

struct ActionBarView: View {
    let onClear: () -> Void
    let onCopy: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button("清空", action: onClear)
                .buttonStyle(.bordered)

            Spacer()

            Button("复制结果", action: onCopy)
                .buttonStyle(.borderedProminent)
        }
    }
}
```

---

## 10) 三个引擎（MVP 实现要点与验收）

> 这里给到“接口 + 行为约束 + 测试点”，你可以按此实现细节（我也可以下一步直接把三引擎的完整实现代码补齐）。

### 10.1 MathEngine（要点）

* 解析允许字符，否则返回 `nil`（低置信度不参与）
* 支持 `%` 的 MVP 规则
* 输出格式：去掉多余 `.0`，合理保留小数（例如最多 8 位）

**验收用例：**

* `(1+2)*3` → `9`
* `2^10` → `1024`
* `100+10%` → `110`

### 10.2 TimeZoneEngine（要点）

* `now` 使用当前时间（本地时区）作为源
* `HH:mm` 默认当天本地日期（若转换跨天，subtitle 必须显示日期）
* `to <TZ>` 必须存在，否则返回 `nil`

**验收用例：**

* `now to UTC` → 当前 UTC
* `14:02 to JST` → 正确转换并处理跨天显示

### 10.3 CurrencyEngine（要点）

* 从输入中解析 amount + base + quote
* quote 缺失则默认 `CNY`（MVP）
* 网络请求前先查缓存；成功后更新缓存
* 网络失败时：有缓存则 `isFromCache = true`，无缓存返回错误结果（但 kind 仍为 currency）

**验收用例：**

* `$100 to CNY`（有网）→ `¥xxx.xx`
* 断网（有缓存）→ 返回缓存并标记

---

## 11) 测试与验收清单（MVP Gate）

* 单元测试：
  * MathEngine：至少 10 个表达式用例
  * TimeZoneEngine：`now`、`HH:mm`、跨天、无效 TZ
  * CurrencyEngine：解析、缓存命中、缓存失效、网络失败降级
  * InputParser：多引擎竞争时选最高置信度
* 手动验收：
  * 输入连续快速变化不卡顿
  * 复制结果内容正确（纯文本）
  * 错误态文案清晰

---

## 12) 里程碑（7–10 天）

* Day 1：工程/界面骨架 + ViewModel + debounce
* Day 2：InputParser + Models + 基础格式化
* Day 3–4：MathEngine + Tests
* Day 5–6：TimeZoneEngine + Tests
* Day 7–8：CurrencyEngine + 汇率服务 + 缓存 + Tests
* Day 9–10：体验打磨（错误态、格式化、复制、边界）

---

如果你希望我“直接落地到可编译运行”的程度：我可以在下一条消息里把 **MathEngine / TimeZoneEngine / CurrencyEngine + 汇率缓存与一个示例 API Client（可替换）** 全部补齐为完整 Swift 代码（按上述文件结构拆分）。
