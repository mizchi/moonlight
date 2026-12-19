// 共通ライブラリ - 型定義

///|
/// undefined かどうかチェック
extern "js" fn is_undefined_ffi(value : @js.Any) -> Bool =
  #| (value) => value === undefined

///|
/// エディタオプション（外部から渡される設定）
pub(all) struct EditorOptions {
  width : Int32? // キャンバス幅（デフォルト: コンテナに合わせる）
  height : Int32? // キャンバス高さ（デフォルト: アスペクト比維持）
  gridsnap : Bool // グリッドスナップ（デフォルト: false）
  theme : String? // テーマ ("light" | "dark"、デフォルト: "light")
  zoom : Double? // 初期ズーム（デフォルト: 1.0）
  is_readonly : Bool // 読み取り専用（デフォルト: false）
  toolbar_visible : Bool // ツールバー表示（デフォルト: true）
  initial_svg : String? // 初期SVG（デフォルト: None）
  show_help_button : Bool // ヘルプボタン表示（デフォルト: true）
  github_url : String? // GitHub リンク URL（デフォルト: None）
}

///|
/// デフォルトオプション
pub fn EditorOptions::default() -> EditorOptions {
  {
    width: None,
    height: None,
    gridsnap: false,
    theme: Some("light"),
    zoom: Some(1.0),
    is_readonly: false,
    toolbar_visible: true,
    initial_svg: None,
    show_help_button: true,
    github_url: None,
  }
}

///|
/// JavaScript オブジェクトから EditorOptions を解析
pub fn EditorOptions::from_js(obj : @js.Any) -> EditorOptions {
  let default_opts = EditorOptions::default()
  let width : Int32? = if is_undefined_ffi(obj._get("width")) {
    None
  } else {
    Some(obj._get("width").cast())
  }
  let height : Int32? = if is_undefined_ffi(obj._get("height")) {
    None
  } else {
    Some(obj._get("height").cast())
  }
  let gridsnap : Bool = if is_undefined_ffi(obj._get("gridsnap")) {
    default_opts.gridsnap
  } else {
    obj._get("gridsnap").cast()
  }
  let theme : String? = if is_undefined_ffi(obj._get("theme")) {
    default_opts.theme
  } else {
    Some(obj._get("theme").cast())
  }
  let zoom : Double? = if is_undefined_ffi(obj._get("zoom")) {
    default_opts.zoom
  } else {
    Some(obj._get("zoom").cast())
  }
  let is_readonly : Bool = if is_undefined_ffi(obj._get("readonly")) {
    default_opts.is_readonly
  } else {
    obj._get("readonly").cast()
  }
  let toolbar_visible : Bool = if is_undefined_ffi(obj._get("toolbarVisible")) {
    default_opts.toolbar_visible
  } else {
    obj._get("toolbarVisible").cast()
  }
  let initial_svg : String? = if is_undefined_ffi(obj._get("initialSvg")) {
    None
  } else {
    Some(obj._get("initialSvg").cast())
  }
  let show_help_button : Bool = if is_undefined_ffi(obj._get("showHelpButton")) {
    default_opts.show_help_button
  } else {
    obj._get("showHelpButton").cast()
  }
  let github_url : String? = if is_undefined_ffi(obj._get("githubUrl")) {
    None
  } else {
    Some(obj._get("githubUrl").cast())
  }
  {
    width,
    height,
    gridsnap,
    theme,
    zoom,
    is_readonly,
    toolbar_visible,
    initial_svg,
    show_help_button,
    github_url,
  }
}

///|
/// プレビューオプション
pub(all) struct PreviewOptions {
  width : Int32? // 幅
  height : Int32? // 高さ
  click_to_edit : Bool // クリックでモーダルを開く
  modal_fullscreen : Bool // モーダルをフルスクリーンにする
}

///|
/// デフォルトプレビューオプション
pub fn PreviewOptions::default() -> PreviewOptions {
  { width: None, height: None, click_to_edit: true, modal_fullscreen: false, }
}
