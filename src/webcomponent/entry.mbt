// WebComponents モード - エントリポイント
// SSR 対応: Declarative Shadow DOM + 遅延 hydration
//
// チャンク設計:
// 1. このファイル (shell): カスタム要素登録 + プレビュー + Edit ボタン (~5KB)
// 2. editor モジュール: 編集クリック時に動的 import (~150KB)

///|
/// エディタモジュールの URL（同じオリジンから読み込み）
extern "js" fn get_editor_module_url() -> String =
  #| () => {
  #|   const currentScript = document.currentScript;
  #|   if (currentScript?.src) {
  #|     return currentScript.src.replace('.component.js', '.editor.js');
  #|   }
  #|   return './moonlight-editor.editor.js';
  #| }

///|
/// カスタム要素を定義（軽量シェル）
extern "js" fn define_custom_element(editor_url : String) =
  #| (editorUrl) => {
  #|   class MoonlightEditorElement extends HTMLElement {
  #|     // 配布用スクリプトは隣のチャンクを読み込む。Vite ではエントリ側で差し替える。
  #|     static loadEditor = () => import(/* @vite-ignore */ editorUrl);
  #|
  #|     static get observedAttributes() {
  #|       return ['width', 'height', 'theme', 'readonly', 'trigger'];
  #|     }
  #|
  #|     constructor() {
  #|       super();
  #|       this._handle = null;
  #|       this._loading = null;
  #|     }
  #|
  #|     connectedCallback() {
  #|       // Light DOM の子要素がパースされるのを待つ
  #|       requestAnimationFrame(() => {
  #|         // Declarative Shadow DOM があれば再利用、なければ作成
  #|         if (!this.shadowRoot) {
  #|           this._createPreviewShadow();
  #|         }
  #|         this._setupEditButton();
  #|         this._setupHoverTrigger();
  #|       });
  #|     }
  #|
  #|     _sourceSvg() {
  #|       return this.querySelector(':scope > template')?.content.querySelector('svg')
  #|         ?? this.querySelector(':scope > svg')
  #|         ?? this.shadowRoot?.querySelector('.preview-container svg');
  #|     }
  #|
  #|     _createPreviewShadow() {
  #|       const shadow = this.attachShadow({ mode: 'open' });
  #|       const width = this.getAttribute('width') || '400';
  #|       const height = this.getAttribute('height') || '300';
  #|       const theme = this.getAttribute('theme') || 'light';
  #|       const bg = theme === 'dark' ? '#1a1a2e' : '#ffffff';
  #|       const svg = this._sourceSvg();
  #|       const svgHtml = svg ? svg.outerHTML : `<svg viewBox="0 0 ${width} ${height}" style="background:${bg}"></svg>`;
  #|
  #|       shadow.innerHTML = `
  #|         <style>
  #|           :host { display: block; position: relative; }
  #|           .preview-container { position: relative; border: 1px solid #e0e0e0; border-radius: 4px; overflow: hidden; box-sizing: border-box; }
  #|           .preview-container svg { display: block; width: 100%; height: auto; box-sizing: border-box; }
  #|           .edit-btn { position: absolute; top: 8px; right: 8px; padding: 8px 16px; background: #2196f3; color: white; border: none; border-radius: 4px; cursor: pointer; font: 14px system-ui, sans-serif; box-shadow: 0 2px 4px rgba(0,0,0,0.2); display: flex; align-items: center; gap: 6px; }
  #|           .edit-btn:hover { background: #1976d2; }
  #|           .edit-btn.loading { opacity: 0.8; cursor: wait; }
  #|           .spinner { width: 14px; height: 14px; border: 2px solid rgba(255,255,255,0.3); border-top-color: white; border-radius: 50%; animation: spin 0.8s linear infinite; display: none; }
  #|           .edit-btn.loading .spinner { display: block; }
  #|           .edit-btn.loading .btn-text { display: none; }
  #|           @keyframes spin { to { transform: rotate(360deg); } }
  #|           .editor-container { position: relative; border: 1px solid #e0e0e0; border-radius: 4px; overflow: hidden; box-sizing: border-box; }
  #|           .editor-container *, .editor-container *::before, .editor-container *::after { margin: 0; padding: 0; box-sizing: border-box; }
  #|           .editor-container svg { display: block; }
  #|         </style>
  #|         <div class="preview-container">
  #|           ${svgHtml}
  #|           <button class="edit-btn" data-action="edit">
  #|             <span class="btn-text">Edit</span>
  #|             <span class="spinner"></span>
  #|           </button>
  #|         </div>
  #|       `;
  #|     }
  #|
  #|     _setupEditButton() {
  #|       const btn = this.shadowRoot?.querySelector('[data-action="edit"]');
  #|       btn?.addEventListener('click', () => this.startEditing());
  #|     }
  #|
  #|     _setupHoverTrigger() {
  #|       const trigger = this.getAttribute('trigger');
  #|       if (trigger !== 'hover') return;
  #|
  #|       const container = this.shadowRoot?.querySelector('.preview-container');
  #|       if (!container) return;
  #|
  #|       container.addEventListener('pointerenter', () => this.startEditing(), { once: true });
  #|     }
  #|
  #|     async _hydrate() {
  #|       const btn = this.shadowRoot?.querySelector('[data-action="edit"]');
  #|       btn?.classList.add('loading');
  #|       try {
  #|         const module = await MoonlightEditorElement.loadEditor();
  #|         const svg = this._sourceSvg();
  #|         const initialSvg = svg?.outerHTML || '';
  #|
  #|         // viewBox からドキュメントサイズを取得
  #|         const viewBox = svg?.getAttribute('viewBox')?.split(/\s+/).map(Number) || [0, 0, 400, 300];
  #|         const docWidth = viewBox[2] || 400;
  #|         const docHeight = viewBox[3] || 300;
  #|
  #|         // プレビューの実際のサイズを取得
  #|         const shadow = this.shadowRoot;
  #|         const previewContainer = shadow.querySelector('.preview-container');
  #|         const previewRect = previewContainer?.getBoundingClientRect();
  #|         const containerWidth = Math.round(previewRect?.width || docWidth);
  #|         const containerHeight = Math.round(previewRect?.height || docHeight);
  #|
  #|         // ズームレベルを計算（プレビューと同じスケールを維持）
  #|         const zoom = Math.min(containerWidth / docWidth, containerHeight / docHeight);
  #|
  #|         // Shadow DOM をエディタで置き換え
  #|         shadow.innerHTML = '<div class="editor-container"></div>';
  #|         const container = shadow.querySelector('.editor-container');
  #|
  #|         // エディタを初期化（ドキュメントサイズ + ズームで同じ見た目を維持）
  #|         const options = {
  #|           width: containerWidth,
  #|           height: containerHeight,
  #|           doc_width: docWidth,
  #|           doc_height: docHeight,
  #|           zoom: zoom,
  #|           theme: this.getAttribute('theme') || 'light',
  #|           is_readonly: this.hasAttribute('readonly'),
  #|           initial_svg: initialSvg  // 空文字でも渡す（デモ防止）
  #|         };
  #|
  #|         this._handle = module.createEditor(container, options);
  #|
  #|         // 保留中の onChange コールバックを登録
  #|         if (this._pendingOnChange) {
  #|           this._pendingOnChange.forEach(cb => this._handle.onChange(cb));
  #|           this._pendingOnChange = null;
  #|         }
  #|       } catch (e) {
  #|         this._loading = null;
  #|         console.error('Failed to load editor:', e);
  #|         if (btn) {
  #|           btn.textContent = 'Error - Retry';
  #|           btn.classList.remove('loading');
  #|         }
  #|       }
  #|     }
  #|
  #|     // Public API
  #|     exportSvg() {
  #|       if (this._handle) return this._handle.exportSvg();
  #|       return this._sourceSvg()?.outerHTML || '<svg></svg>';
  #|     }
  #|
  #|     importSvg(svg) { this._handle?.importSvg?.(svg); }
  #|     clear() { this._handle?.clear?.(); }
  #|     hasFocus() { return this._handle?.hasFocus?.() || false; }
  #|
  #|     // イベント購読 API
  #|     onChange(callback) {
  #|       if (this._handle) {
  #|         return this._handle.onChange(callback);
  #|       }
  #|       // hydration 前は保留リストに追加
  #|       this._pendingOnChange = this._pendingOnChange || [];
  #|       this._pendingOnChange.push(callback);
  #|       return () => {
  #|         this._pendingOnChange = this._pendingOnChange?.filter(c => c !== callback);
  #|       };
  #|     }
  #|
  #|     // 明示的に hydration を開始
  #|     startEditing() { return this._loading ??= this._hydrate(); }
  #|   }
  #|
  #|   customElements.define('moonlight-editor', MoonlightEditorElement);
  #| }

///|
/// メイン関数（軽量シェルのみ登録）
fn main {
  let editor_url = get_editor_module_url()
  define_custom_element(editor_url)
}
