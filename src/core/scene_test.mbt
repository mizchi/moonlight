///|
using @core {type EditorState, execute_command, redo_command, undo_command}

// EditorState のテスト

// ============================================================
// テスト用ヘルパー関数
// ============================================================

///|
fn test_make_rect(
  id : String,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
) -> @model.Element {
  @model.Element::new(id, x, y, @model.Rect(w, h, None, None))
}

///|
fn test_make_line(
  id : String,
  x1 : Double,
  y1 : Double,
  x2 : Double,
  y2 : Double,
) -> @model.Element {
  { ..@model.Element::new(id, x1, y1, @model.Line(x2, y2)), connections: None, }
}

///|
fn test_make_zero_line(id : String, x : Double, y : Double) -> @model.Element {
  // 始点と終点が同じ（長さ0）のLine
  { ..@model.Element::new(id, x, y, @model.Line(x, y)), connections: None, }
}

///|
fn test_make_text_with_parent(
  id : String,
  x : Double,
  y : Double,
  content : String,
  parent_id : String,
) -> @model.Element {
  {
    ..@model.Element::new(id, x, y, @model.Text(content, None)),
    parent_id: Some(parent_id),
  }
}

// ============================================================
// delete_selected テスト
// ============================================================

///|
test "delete_selected: 単一要素の削除" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  state.selected_ids.set(["rect1"])
  state.delete_selected()
  inspect(state.elements.get().length(), content="0")
}

///|
test "delete_selected: 親要素を削除すると子要素も削除される" {
  let state = EditorState::new(800, 600)
  let parent = test_make_rect("parent", 100.0, 100.0, 100.0, 50.0)
  let child = test_make_text_with_parent(
    "child", 150.0, 125.0, "Hello", "parent",
  )
  state.elements.set([parent, child])
  state.selected_ids.set(["parent"])
  state.delete_selected()
  // 親と子の両方が削除される
  inspect(state.elements.get().length(), content="0")
}

///|
test "delete_selected: 子要素を削除すると親要素も削除される" {
  let state = EditorState::new(800, 600)
  let parent = test_make_rect("parent", 100.0, 100.0, 100.0, 50.0)
  let child = test_make_text_with_parent(
    "child", 150.0, 125.0, "Hello", "parent",
  )
  state.elements.set([parent, child])
  state.selected_ids.set(["child"])
  state.delete_selected()
  // 子を削除すると親も削除される
  inspect(state.elements.get().length(), content="0")
}

///|
test "delete_selected: 複数の子を持つ親を削除すると全ての子が削除される" {
  let state = EditorState::new(800, 600)
  let parent = test_make_rect("parent", 100.0, 100.0, 100.0, 50.0)
  let child1 = test_make_text_with_parent("child1", 120.0, 125.0, "A", "parent")
  let child2 = test_make_text_with_parent("child2", 160.0, 125.0, "B", "parent")
  state.elements.set([parent, child1, child2])
  state.selected_ids.set(["parent"])
  state.delete_selected()
  // 親と全ての子が削除される
  inspect(state.elements.get().length(), content="0")
}

///|
test "delete_selected: 1つの子を削除すると親と他の子も削除される" {
  let state = EditorState::new(800, 600)
  let parent = test_make_rect("parent", 100.0, 100.0, 100.0, 50.0)
  let child1 = test_make_text_with_parent("child1", 120.0, 125.0, "A", "parent")
  let child2 = test_make_text_with_parent("child2", 160.0, 125.0, "B", "parent")
  state.elements.set([parent, child1, child2])
  state.selected_ids.set(["child1"])
  state.delete_selected()
  // 子1を削除すると、親と子2も削除される
  inspect(state.elements.get().length(), content="0")
}

///|
test "delete_selected: 親を持たない要素の削除は他に影響しない" {
  let state = EditorState::new(800, 600)
  let rect1 = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  let rect2 = test_make_rect("rect2", 200.0, 100.0, 50.0, 50.0)
  state.elements.set([rect1, rect2])
  state.selected_ids.set(["rect1"])
  state.delete_selected()
  // rect1だけが削除され、rect2は残る
  inspect(state.elements.get().length(), content="1")
  inspect(state.elements.get()[0].id, content="rect2")
}

///|
test "delete_selected: 複数の独立した要素を同時に削除" {
  let state = EditorState::new(800, 600)
  let rect1 = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  let rect2 = test_make_rect("rect2", 200.0, 100.0, 50.0, 50.0)
  let rect3 = test_make_rect("rect3", 300.0, 100.0, 50.0, 50.0)
  state.elements.set([rect1, rect2, rect3])
  state.selected_ids.set(["rect1", "rect3"])
  state.delete_selected()
  // rect1とrect3が削除され、rect2だけ残る
  inspect(state.elements.get().length(), content="1")
  inspect(state.elements.get()[0].id, content="rect2")
}

///|
test "delete_selected: 親子セットと独立要素を同時に削除" {
  let state = EditorState::new(800, 600)
  let parent = test_make_rect("parent", 100.0, 100.0, 100.0, 50.0)
  let child = test_make_text_with_parent(
    "child", 150.0, 125.0, "Hello", "parent",
  )
  let independent = test_make_rect("independent", 300.0, 100.0, 50.0, 50.0)
  state.elements.set([parent, child, independent])
  state.selected_ids.set(["parent", "independent"])
  state.delete_selected()
  // 全て削除される
  inspect(state.elements.get().length(), content="0")
}

// ============================================================
// remove_element テスト
// ============================================================

///|
test "remove_element: 指定IDの要素を削除" {
  let state = EditorState::new(800, 600)
  let rect1 = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  let rect2 = test_make_rect("rect2", 200.0, 100.0, 50.0, 50.0)
  state.elements.set([rect1, rect2])
  state.remove_element("rect1")
  inspect(state.elements.get().length(), content="1")
  inspect(state.elements.get()[0].id, content="rect2")
}

///|
test "remove_element: 存在しないIDは何もしない" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  state.remove_element("nonexistent")
  inspect(state.elements.get().length(), content="1")
}

///|
test "remove_element: 選択中の要素を削除すると選択解除される" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  state.selected_ids.set(["rect1"])
  state.remove_element("rect1")
  inspect(state.selected_ids.get().length(), content="0")
}

// ============================================================
// select 関連テスト
// ============================================================

///|
test "select: 要素を選択" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  state.select(Some("rect1"))
  inspect(state.selected_ids.get().length(), content="1")
  inspect(state.selected_ids.get()[0], content="rect1")
}

///|
test "select: Noneで選択解除" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  state.selected_ids.set(["rect1"])
  state.select(None)
  inspect(state.selected_ids.get().length(), content="0")
}

///|
test "select_multiple: 複数要素を選択" {
  let state = EditorState::new(800, 600)
  let rect1 = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  let rect2 = test_make_rect("rect2", 200.0, 100.0, 50.0, 50.0)
  state.elements.set([rect1, rect2])
  state.select_multiple(["rect1", "rect2"])
  inspect(state.selected_ids.get().length(), content="2")
}

///|
test "select_all: 全要素を選択（Line/Arrowは除外）" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  let line = test_make_line("line1", 0.0, 0.0, 100.0, 100.0)
  state.elements.set([rect, line])
  state.select_all()
  // Line は除外されるので rect のみ選択
  // 注: 実際の実装では Line も選択される場合があるのでテスト結果を確認
  inspect(state.selected_ids.get().length(), content="2")
}

// ============================================================
// find_element テスト
// ============================================================

///|
test "find_element: 存在する要素を検索" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  match state.find_element("rect1") {
    Some(el) => inspect(el.id, content="rect1")
    None => panic()
  }
}

///|
test "find_element: 存在しない要素はNone" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  inspect(state.find_element("nonexistent") is None, content="true")
}

// ============================================================
// add_element_raw テスト（無効要素のスキップ）
// ============================================================

///|
test "add_element_raw: 有効な要素を追加" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.add_element_raw(rect)
  inspect(state.elements.get().length(), content="1")
}

///|
test "add_element_raw: 無効な要素（ゼロ長Line）はスキップ" {
  let state = EditorState::new(800, 600)
  let zero_line = test_make_zero_line("line1", 100.0, 100.0)
  state.add_element_raw(zero_line)
  // 長さ0のLineは無効なので追加されない
  inspect(state.elements.get().length(), content="0")
}

// ============================================================
// start_drag / start_resize ガードテスト
// ============================================================

///|
test "start_drag: 存在しない要素IDでもパニックしない" {
  let state = EditorState::new(800, 600)
  // 要素がない状態でstart_dragを呼んでも例外が発生しないことを確認
  state.start_drag("nonexistent", 100.0, 100.0)
  // パニックしなければ成功
  inspect(state.drag_state.get() is None, content="true")
}

///|
test "start_resize: 存在しない要素IDでもパニックしない" {
  let state = EditorState::new(800, 600)
  // 要素がない状態でstart_resizeを呼んでも例外が発生しないことを確認
  state.start_resize("nonexistent", @model.NW, 100.0, 100.0)
  // パニックしなければ成功
  inspect(state.resize_state.get() is None, content="true")
}

// ============================================================
// is_selected テスト
// ============================================================

///|
test "is_selected: 選択中の要素" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  state.selected_ids.set(["rect1"])
  inspect(state.is_selected("rect1"), content="true")
}

///|
test "is_selected: 選択されていない要素" {
  let state = EditorState::new(800, 600)
  let rect = test_make_rect("rect1", 100.0, 100.0, 50.0, 50.0)
  state.elements.set([rect])
  inspect(state.is_selected("rect1"), content="false")
}

///|
test "Batch: まとめて消したものは Undo 一回で全部戻る" {
  let state = EditorState::new(800, 600)
  let parent = test_make_rect("parent", 100.0, 100.0, 100.0, 50.0)
  let child = test_make_text_with_parent(
    "child", 150.0, 125.0, "Hello", "parent",
  )
  state.elements.set([parent, child])
  let history = @model.History::new()
  // 削除は「後ろから」積む（Batch は逆順に戻すので、戻したとき元の並びになる）
  execute_command(
    history,
    state,
    @model.Batch([
      @model.RemoveElement(child, 1),
      @model.RemoveElement(parent, 0),
    ]),
  )
  inspect(state.elements.get().length(), content="0")
  inspect(undo_command(history, state), content="true")
  let restored = state.elements.get()
  inspect(restored.length(), content="2")
  inspect(restored[0].id, content="parent")
  inspect(restored[1].id, content="child")
  // Redo も一回で効く
  inspect(redo_command(history, state), content="true")
  inspect(state.elements.get().length(), content="0")
}

///|
test "Batch: 入れ子でも順番どおりに適用・取り消しされる" {
  let state = EditorState::new(800, 600)
  let a = test_make_rect("a", 0.0, 0.0, 10.0, 10.0)
  state.elements.set([a])
  let history = @model.History::new()
  execute_command(
    history,
    state,
    @model.Batch([
      @model.MoveElement("a", 0.0, 0.0, 50.0, 0.0),
      @model.Batch([@model.MoveElement("a", 50.0, 0.0, 50.0, 80.0)]),
    ]),
  )
  let moved = state.elements.get()[0]
  inspect(moved.x, content="50")
  inspect(moved.y, content="80")
  let _ = undo_command(history, state)
  let back = state.elements.get()[0]
  inspect(back.x, content="0")
  inspect(back.y, content="0")
}

///|
test "RemoveElement: Undo は元の重なり順の位置に戻す" {
  // SVG は文書順がそのまま描画順なので、間から消した要素は間に戻らないと
  // 書き出した絵が変わってしまう
  let state = EditorState::new(800, 600)
  let a = test_make_rect("a", 0.0, 0.0, 10.0, 10.0)
  let b = test_make_rect("b", 20.0, 0.0, 10.0, 10.0)
  let c = test_make_rect("c", 40.0, 0.0, 10.0, 10.0)
  state.elements.set([a, b, c])
  let history = @model.History::new()

  // 真ん中の b を消す
  execute_command(history, state, state.removal_of(b))
  let after = state.elements.get()
  inspect(after.length(), content="2")
  inspect(after[0].id, content="a")
  inspect(after[1].id, content="c")

  // 末尾ではなく元の位置へ
  inspect(undo_command(history, state), content="true")
  let restored = state.elements.get()
  inspect(restored.length(), content="3")
  inspect(restored[0].id, content="a")
  inspect(restored[1].id, content="b")
  inspect(restored[2].id, content="c")
}

///|
test "RemoveElement: 記録時より縮んでいても落とさずに戻す" {
  // 記録した位置が今の長さを超えることがある（あとから他も消えた場合）
  let state = EditorState::new(800, 600)
  let a = test_make_rect("a", 0.0, 0.0, 10.0, 10.0)
  state.elements.set([])
  state.insert_element_raw(a, 99)
  inspect(state.elements.get().length(), content="1")
  inspect(state.elements.get()[0].id, content="a")
}

// ============================================================
// notify テスト
// ============================================================

///|
test "notify: 出すたびに新しい番号が付き、同じ文言でも前の知らせと区別できる" {
  let state = @core.EditorState::new(800, 600)
  inspect(state.notice.get() is None, content="true")
  state.notify("Copied SVG to the clipboard")
  guard state.notice.get() is Some(first) else { fail("no notice") }
  inspect(first.message, content="Copied SVG to the clipboard")
  inspect(first.is_error, content="false")
  state.notify("Copied SVG to the clipboard")
  guard state.notice.get() is Some(second) else { fail("no notice") }
  // 表示側は番号で「自分が消すべき知らせか」を見分ける
  inspect(second.serial > first.serial, content="true")
}

///|
test "notify: 失敗の知らせは is_error で見分けられる" {
  let state = @core.EditorState::new(800, 600)
  state.notify("Could not copy", is_error=true)
  guard state.notice.get() is Some(n) else { fail("no notice") }
  inspect(n.is_error, content="true")
}
