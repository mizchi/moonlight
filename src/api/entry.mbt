// ESM API for moonlight editor
// Usage:
//   import { createEditor } from '@mizchi/moonlight';
//   const editor = createEditor(container, { width: 800, height: 600 });

///|
/// Create editor instance
/// Returns handle object with methods: exportSvg, importSvg, clear, destroy, hasFocus, onChange
#export_name("createEditor")
pub fn createEditor(container : @js.Any, options : @js.Any) -> @js.Any {
  let opts = @editor.EmbedOptions::from_js(options)
  @editor.create_js_editor(container, opts)
}
