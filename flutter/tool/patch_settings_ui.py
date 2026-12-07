#!/usr/bin/env python3
"""Apply local UI patches to the vendored settings_ui package after `flutter pub get`.

The upstream Android section renders a full-bleed, right-angle block. We wrap
each section in a rounded floating card with side margins, a soft shadow and a
thin stroke. Idempotent: if the source is missing or already patched, exit 0
so the CI build is never blocked by a cosmetic patch.
"""
import glob
import os
import sys

home = os.path.expanduser("~")
candidates = glob.glob(
    os.path.join(
        home,
        ".pub-cache",
        "hosted",
        "pub.dev",
        "settings_ui-*",
        "lib",
        "src",
        "sections",
        "platforms",
        "android_settings_section.dart",
    )
)

if not candidates:
    print("settings_ui package not found; skipping card patch")
    sys.exit(0)

path = candidates[0]
print(f"patching {path}")
with open(path, "r", encoding="utf-8") as f:
    src = f.read()

OLD = """  Widget buildSectionBody(BuildContext context) {
    final theme = SettingsTheme.of(context);
    final scaleFactor = MediaQuery.of(context).textScaleFactor;
    final tileList = buildTileList();

    if (title == null) {
      return tileList;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
            top: 24 * scaleFactor,
            bottom: 10 * scaleFactor,
            start: 24,
            end: 24,
          ),
          child: DefaultTextStyle(
            style: TextStyle(
              color: theme.themeData.titleTextColor,
            ),
            child: title!,
          ),
        ),
        Container(
          color: theme.themeData.settingsSectionBackground,
          child: tileList,
        ),
      ],
    );
  }"""

NEW = """  Widget buildSectionBody(BuildContext context) {
    final theme = SettingsTheme.of(context);
    final scaleFactor = MediaQuery.of(context).textScaleFactor;
    final tileList = buildTileList();

    Widget card(Widget child) => Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 0, 14, 10),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: theme.themeData.settingsSectionBackground,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                  color: Colors.white.withOpacity(0.12), width: 1),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x14234696),
                    blurRadius: 18,
                    offset: Offset(0, 8))
              ],
            ),
            child: child,
          ),
        );

    if (title == null) {
      return card(tileList);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
            top: 24 * scaleFactor,
            bottom: 10 * scaleFactor,
            start: 20,
            end: 20,
          ),
          child: DefaultTextStyle(
            style: TextStyle(
              color: theme.themeData.titleTextColor,
            ),
            child: title!,
          ),
        ),
        card(tileList),
      ],
    );
  }"""

if "Widget card(Widget child)" in src:
    print("already patched; skipping")
    sys.exit(0)

if OLD not in src:
    print("WARNING: upstream section body did not match; leaving as-is")
    sys.exit(0)

with open(path, "w", encoding="utf-8") as f:
    f.write(src.replace(OLD, NEW))
print("settings_ui card patch applied")
