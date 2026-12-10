#!/usr/bin/env bats
# Unit tests for visual distinctions in the new-workspace worktree picker.

@test "root worktree row uses a distinct accent color" {
    local source_file="$BATS_TEST_DIRNAME/../lib/new_workspace_dialog.swift"
    local picker_body
    picker_body="$(<"$source_file")"

    [[ "$picker_body" == *'let rowColor = isRoot ? Theme.Color.accentBlue : Theme.Color.textPrimary'* ]]
    [[ "$picker_body" == *'.foregroundColor: rowColor'* ]]
}

@test "worktree rows use a screen-limited scroll view" {
    local source_file="$BATS_TEST_DIRNAME/../lib/new_workspace_dialog.swift"
    local picker
    picker="$(sed -n '/^func showPickWorktree(/,/^}$/p' "$source_file")"

    [[ "$picker" == *'let scrollView = NSScrollView()'* ]]
    [[ "$picker" == *'scrollView.documentView = stackContainer'* ]]
    [[ "$picker" == *'screen.visibleFrame.height'* ]]
    [[ "$picker" == *'scrollView.heightAnchor.constraint(equalToConstant: listHeight)'* ]]
    [[ "$picker" == *'scrollView.contentView.scroll(to: .zero)'* ]]

    local layout
    layout="$(sed -n '/^func relayout()/,/^}$/p' "$source_file")"
    [[ "$layout" == *'visibleFrame.maxY - finalH - 16'* ]]
}

@test "worktree rows support arrow and return keys" {
    local source_file="$BATS_TEST_DIRNAME/../lib/new_workspace_dialog.swift"
    local picker
    picker="$(sed -n '/^func showPickWorktree(/,/^}$/p' "$source_file")"

    [[ "$picker" == *'event.keyCode == 126'* ]]
    [[ "$picker" == *'event.keyCode == 125'* ]]
    [[ "$picker" == *'event.keyCode == 36 || event.keyCode == 76'* ]]
    [[ "$picker" == *'performClick(nil)'* ]]
    [[ "$picker" == *'scrollToVisible(button.frame)'* ]]
}

@test "folder picker returns focus to the dialog window" {
    local source_file="$BATS_TEST_DIRNAME/../lib/new_workspace_dialog.swift"
    local picker
    picker="$(sed -n '/^func showFilePicker() -> String? {/,/^}$/p' "$source_file")"
    local runModal_line floating_line
    runModal_line="$(grep -n 'panel.runModal()' <<<"$picker" | cut -d: -f1)"
    floating_line="$(grep -n 'win.level = .floating' <<<"$picker" | cut -d: -f1)"

    [ -n "$runModal_line" ]
    [ -n "$floating_line" ]
    [ "$floating_line" -gt "$runModal_line" ]
    grep -Fq 'restoreDialogFocus()' <<<"$picker" || false
    grep -Fq 'asyncAfter' <<<"$picker" || false
    grep -Fq 'win.level = previousLevel' <<<"$picker" || false
    grep -Fq 'win.orderFrontRegardless()' "$source_file" || false
}
