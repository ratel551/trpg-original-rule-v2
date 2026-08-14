# Formal UI Typography

更新日: 2026-08-14

## 正式フォント

- FontTitleJP: Noto Serif CJK JP SemiBold
- FontBodyJP: Noto Serif CJK JP Regular
- FontSmallJP: Noto Serif CJK JP Regular
- FontTitleLatin: EB Garamond SemiBold
- FontBodyLatin: EB Garamond Regular
- Numeric: Noto Serif CJK JP Regular

フォントは `assets/fonts/formal/` へ同梱し、WindowsのSystemFontへ依存しない。Noto Serif CJKとEB GaramondはいずれもSIL Open Font License 1.1であり、同じフォルダへライセンス本文を保存する。

## 実装方針

基本サイズ、色、line spacing、役割別Fontは `ui/theme/trpg_theme.tres` が管理する。430x932向けサイズは `FormalTypography` が役割名に応じて適用する。本文・台詞・選択肢はRegular、タイトルと重要見出しだけSemiBoldを使用する。

`FormalUIAssets` は各装飾枠のsafe_left / safe_top / safe_right / safe_bottomを一元管理する。文字は画像へ焼き込まず、GodotのLabel、RichTextLabel、Buttonで描画する。

## Overflow

- Navigation: 1行。幅に応じて21pxから18pxまで縮小し、それ以下にはしない。
- Choice: word-smart wrap、最大2行を想定した高さ。
- 本文: wrap、高さ可変。
- Scenario title: 最大2行。
- Caption: 1行ellipsis。

## 配色

本文は既存Themeのwarm off-whiteを使用し、pure whiteを使用しない。ホバーも黄白色に留める。
