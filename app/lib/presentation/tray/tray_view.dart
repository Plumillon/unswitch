import 'dart:io';

import 'package:nativeapi/nativeapi.dart' as native show Size;
import 'package:tray_manager/tray_manager.dart';

import '../formatters/menu_formatter.dart';

/// Draws a [MenuModel] in the menu bar. Holds every native object it created:
/// a collected [TrayIcon] removes the icon.
class TrayView {
  static const String _restingIcon = 'assets/tray/resting.png';
  static const String _readyIcon = 'assets/tray/ready.png';
  static const String _overloadedIcon = 'assets/tray/overloaded.png';

  final TrayIcon _trayIcon;
  final Menu _menu;
  final Image? _resting;
  final Image? _ready;
  final Image? _overloaded;
  final List<MenuItem> _items = [];
  MenuModel? _shown;

  TrayView._(
    this._trayIcon,
    this._menu,
    this._resting,
    this._ready,
    this._overloaded,
  );

  /// Null when the system tray is not available. [onClick] runs on a left
  /// click; a right click opens the menu, after [onRightClick].
  static TrayView? create({
    required void Function() onClick,
    required void Function() onRightClick,
  }) {
    final trayIcon = TrayIcon.create();
    final menu = Menu.create();
    if (trayIcon == null || menu == null) return null;
    trayIcon
      ..isIconTemplate = true
      ..iconSize = const native.Size(width: 18, height: 18)
      ..setTooltip('Unswitch')
      ..setContextMenuTrigger(ContextMenuTrigger.rightClicked)
      // The native side only handles clicks once a listener exists; the
      // trigger above then opens the menu by itself.
      ..addListener((event) {
        if (event is TrayIconClickedEvent) onClick();
        if (event is TrayIconRightClickedEvent) onRightClick();
      });
    return TrayView._(
      trayIcon,
      menu,
      ImageAsset.fromAsset(_restingIcon),
      ImageAsset.fromAsset(_readyIcon),
      ImageAsset.fromAsset(_overloadedIcon),
    );
  }

  /// [onAction] runs when a clickable line is clicked.
  void render(MenuModel model, {void Function(MenuAction)? onAction}) {
    if (model == _shown) return;
    _shown = model;

    _trayIcon.icon = switch (model.glyph) {
      TrayGlyph.resting => _resting,
      TrayGlyph.ready => _ready,
      TrayGlyph.overloaded => _overloaded,
    };
    _menu.clear();
    _items.clear();
    for (final line in model.lines) {
      if (line.isSeparator) {
        _menu.addSeparator();
        continue;
      }
      final checked = line.checked;
      final item = MenuItem.createWithLabelAndType(
        line.label,
        checked == null ? MenuItemType.normal : MenuItemType.checkbox,
      );
      if (item == null) continue;
      final action = line.action;
      item.isEnabled = action != null;
      if (checked != null) {
        item.state = checked ? MenuItemState.checked : MenuItemState.unchecked;
      }
      if (action != null && onAction != null) {
        item.addListener((event) {
          if (event is MenuItemClickedEvent) onAction(action);
        });
      }
      _items.add(item);
      _menu.addItem(item);
    }
    _menu.addSeparator();
    final quit = MenuItem.createWithLabelAndType(
      'Quit Unswitch',
      MenuItemType.normal,
    );
    if (quit != null) {
      quit.addListener((event) {
        if (event is MenuItemClickedEvent) exit(0);
      });
      _items.add(quit);
      _menu.addItem(quit);
    }
    _trayIcon
      ..setContextMenu(_menu)
      ..setVisible(true);
  }
}
