# Accessibility

- All toolbar buttons and library controls have `accessibilityLabel`s; selection state uses `.isSelected` trait.
- Empty states combine children into one accessibility element.
- Dynamic Type: UI uses semantic fonts (`.body`, `.headline`, `.caption`); the text overlay uses `adjustsFontForContentSizeCategory`.
- Reduce Motion: no custom animations rely on motion; system transitions only.
- Contrast: ink colors include a near-black default; highlighter uses alpha over white paper which meets contrast for annotation purposes.
- Keyboard: full iPad keyboard support for text editing; keyboard shortcuts for undo/redo come from `UIResponderStandardEditActions` via the text view.
- Not color-only: tool selection also shows icon + label; favorite uses a star icon plus context label.
