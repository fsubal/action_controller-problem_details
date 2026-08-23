# ActionController::ProblemDetails

RFC 9457 Problem Details を Rails の API で扱うための gem です。

## 全体の流れ

```
raise Error (Problem を保持)
  └─ ControllerMethods の rescue_from
       └─ render problem: (Renderers.add :problem)
            ├─ TypeUrl.resolve  … type slug → 絶対 URL
            ├─ Problem#to_h     … title の i18n 解決 / about:blank 処理
            └─ Content-Type: application/problem+json
```

例外を経由しない `render problem: { ... }` も同じレンダラーを通ります。

## 各コンポーネント

### `Problem`

RFC 9457 の1件のエラーを表す immutable な値オブジェクト。Rails にも HTTP にも依存しません。

- `type` は String（URI をそのまま使う）/ Symbol（slug、レンダー時に URL 化）/ nil（about:blank）の3態
- 拡張メンバーが予約メンバー（type/title/status/detail/instance）を上書きしようとしたら `ArgumentError`
- `.from_model` が ActiveModel の errors を `errors` 拡張メンバーに変換。属性名は RFC 6901 の JSON Pointer に落とす（`items[0].name` → `#/items/0/name`、`base` → `#`）
- `#to_h` が title 解決（明示 > i18n > status phrase）と about:blank 時の title 強制を担当

### `Error`

`Problem` を包む例外。サブクラスはクラス名から type slug を導出します（`OutOfStockError` → `:out_of_stock`）。

### `ControllerMethods`

`rescue_from` を仕込む `ActiveSupport::Concern`。open_api gem と違い **Railtie による自動 include はしません** — rescue_from はレスポンスの挙動を変えるため、明示的な include を契約としています。

登録順が意味を持ちます。`rescue_from` は逆順に探索するため、マッピング → gem の `Error` の順に登録することで `Error` が常に最優先になります。マッピングのクラスは文字列で保持し `safe_constantize` で遅延解決するので、ActiveRecord がない環境でも壊れません。

### `TypeUrl`

type slug を実際の URI に解決します。`config.type_url_base` があればそれを使い、なければ `ProblemPage::Engine` のマウントパスをルーティングから探して `request.base_url` と結合します。

マウントされたエンジンは `Mapper::Constraints` などのラッパーの奥にあり、かつ `Engine.app` はエンジン自身ではなくエンジン内部の Rack アプリを返します。したがって「最深部まで unwrap してから比較」すると必ずすり抜けます。`mounts_engine?` は1段ずつ剥がしながら各段で判定します。

### `ProblemPage::Engine`

`app/problems/<slug>.md` を配信する mountable engine。`lib/` 以下に engine を置くため、open_api gem と同様に `find_root` を override しています。

slug は `[a-z0-9_-]+` に制限（path traversal 対策）。Markdown レンダリングは commonmarker / kramdown があれば使い、なければ生テキストを `<pre>` で出します（どちらもランタイム依存にはしていません）。

## テスト方針

spec は Rails を起動せず、doubles で完結させます（open_api gem と同じ方針）。Rails 実機での挙動は `test/dummy` で確認します。

`TypeUrl` のように「Rails の内部構造に依存する」箇所は、doubles が実物とズレると素通りするので、spec 側で実際のルート構造（Constraints ラッパー、`Engine.app` が別物を返すこと）を再現しています。
