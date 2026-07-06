# Markup

Markup is a small native macOS Markdown editor built with Swift Package Manager. It does not require an Xcode project.

## Features

- Plain Markdown editor using native `NSTextView`
- Live rendered preview in Edit, Split, and Preview modes
- Document outline from headings
- Toolbar and menu commands for headings, bold, italic, links, lists, tasks, quotes, inline code, and code blocks
- Word, character, line, and reading-time status
- Markdown tables, task lists, fenced code, block quotes, links, images, and basic inline formatting
- Finder open support for `.md`, `.markdown`, `.mdown`, and `.mkd`
- Free, local, light, and ad-hoc signed

## Build

```sh
scripts/build-app.sh
```

The app bundle is written to:

```text
build/Markup.app
```

## Install as the Markdown Default

```sh
scripts/install.sh
```

By default this installs to:

```text
~/Applications/Markup.app
```

Set `INSTALL_DIR` if you want a different destination:

```sh
INSTALL_DIR=/Applications scripts/install.sh
```

## Test

```sh
swift test
```
