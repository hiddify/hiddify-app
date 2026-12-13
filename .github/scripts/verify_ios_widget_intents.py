#!/usr/bin/env python3
"""Fail when the home screen widget ships without the App Intents metadata of its intents.

From iOS 17 the widget's Hi button runs ToggleVPNIntent in the widget extension, and from iOS 18
the Control Center toggle runs SetVPNIntent there. iOS finds an intent only through the extension's
Metadata.appintents, which Xcode writes at build time. Without it the button does nothing and the
tap goes to the widget's URL, which opens the app (#2832); the build itself still succeeds, so only
this check sees it.
"""

from pathlib import Path
import sys

INTENTS = ("ToggleVPNIntent", "SetVPNIntent")


def fail(message: str) -> None:
    print(f"Widget App Intents: {message}", file=sys.stderr)
    raise SystemExit(1)


def verify_widget_intents(widget: Path) -> None:
    """Checks the widget extension's bundle (the .appex)."""
    if not widget.is_dir():
        fail(f"{widget} is missing")
    actions = widget / "Metadata.appintents" / "extract.actionsdata"
    shown = actions.relative_to(widget.parent)
    if not actions.is_file():
        fail(f"{shown} is missing: iOS cannot run the widget's intents")
    data = actions.read_bytes()
    for intent in INTENTS:
        if intent.encode() not in data:
            fail(f"{shown} does not list {intent}")


def main() -> None:
    if len(sys.argv) != 2:
        fail("usage: verify_ios_widget_intents.py path/to/Hiddify.app")
    verify_widget_intents(Path(sys.argv[1]).resolve() / "PlugIns" / "HiddifyWidget.appex")
    print(f"Widget App Intents verification passed: {', '.join(INTENTS)}")


if __name__ == "__main__":
    main()
