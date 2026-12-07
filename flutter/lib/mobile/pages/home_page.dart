import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/mobile/pages/server_page.dart';
import 'package:flutter_hbb/mobile/pages/settings_page.dart';
import 'package:flutter_hbb/web/settings_page.dart';
import 'package:get/get.dart';
import '../../common.dart';
import '../../common/widgets/chat_page.dart';
import '../../models/platform_model.dart';
import '../../models/state_model.dart';
import 'connection_page.dart';

abstract class PageShape extends Widget {
  final String title = "";
  final Widget icon = Icon(null);
  final List<Widget> appBarActions = [];
}

class HomePage extends StatefulWidget {
  static final homeKey = GlobalKey<HomePageState>();

  HomePage() : super(key: homeKey);

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> {
  var _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;
  final List<PageShape> _pages = [];
  int _chatPageTabIndex = -1;
  bool get isChatPageCurrentTab => isAndroid
      ? _selectedIndex == _chatPageTabIndex
      : false; // change this when ios have chat page

  void refreshPages() {
    setState(() {
      initPages();
    });
  }

  @override
  void initState() {
    super.initState();
    initPages();
  }

  void initPages() {
    _pages.clear();
    if (!bind.isIncomingOnly()) {
      _pages.add(ConnectionPage(
        appBarActions: [],
      ));
    }
    if (isAndroid && !bind.isOutgoingOnly()) {
      _chatPageTabIndex = _pages.length;
      _pages.addAll([ChatPage(type: ChatPageType.mobileMain), ServerPage()]);
    }
    _pages.add(SettingsPage());
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = MyTheme.accent;
    final inactiveColor =
        isDark ? const Color(0xFF9AA6BD) : const Color(0xFF8A94A6);
    final glassColor =
        isDark ? const Color(0x99141B2D) : const Color(0xB3FFFFFF);
    final glassBorder = isDark
        ? Colors.white.withOpacity(0.12)
        : Colors.white.withOpacity(0.9);
    final foreground =
        isDark ? const Color(0xFFEAF1FF) : const Color(0xFF0E1A2E);
    final chatLive = isChatPageCurrentTab &&
        gFFI.chatModel.currentUser != null &&
        gFFI.chatModel.currentKey.peerId.isNotEmpty;

    return WillPopScope(
      onWillPop: () async {
        if (_selectedIndex != 0) {
          setState(() {
            _selectedIndex = 0;
          });
        } else {
          return true;
        }
        return false;
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? const [Color(0xFF0A1122), Color(0xFF05070F)]
                : const [Color(0xFFEAF2FE), Color(0xFFDCE8F8)],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            centerTitle: false,
            titleSpacing: 18,
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            foregroundColor: foreground,
            title: chatLive
                ? appTitle()
                : Text(
                    _tabLabel(_pages[_selectedIndex]),
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: foreground,
                    ),
                  ),
            actions: _pages.elementAt(_selectedIndex).appBarActions,
          ),
          bottomNavigationBar: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Compatibility shim: chat_model.dart and server_page.dart read
              // navigationBarKey.currentWidget as a BottomNavigationBar and use
              // currentIndex / onTap. Keep the real bar mounted but invisible;
              // the visible UI is the glass bar below.
              Offstage(
                offstage: true,
                child: BottomNavigationBar(
                  key: navigationBarKey,
                  currentIndex: _selectedIndex,
                  type: BottomNavigationBarType.fixed,
                  items: _pages
                      .map((page) => BottomNavigationBarItem(
                          icon: page.icon, label: page.title))
                      .toList(),
                  onTap: _onTabTap,
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                      child: Container(
                        height: 64,
                        decoration: BoxDecoration(
                          color: glassColor,
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: glassBorder, width: 1),
                          boxShadow: isDark
                              ? const [
                                  BoxShadow(
                                      color: Color(0x66000000),
                                      blurRadius: 26,
                                      offset: Offset(0, 12))
                                ]
                              : const [
                                  BoxShadow(
                                      color: Color(0x22234696),
                                      blurRadius: 24,
                                      offset: Offset(0, 10))
                                ],
                        ),
                        child: Row(
                          children: List<Widget>.generate(
                              _pages.length,
                              (i) => _buildGlassItem(
                                  i, activeColor, inactiveColor)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: _pages.elementAt(_selectedIndex),
        ),
      ),
    );
  }

  Widget _buildGlassItem(
      int index, Color activeColor, Color inactiveColor) {
    final selected = index == _selectedIndex;
    final page = _pages[index];
    final label = _tabLabel(page);
    final Widget icon =
        page is ChatPage ? page.icon : Icon(_tabIcon(page), size: 23);
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onTabTap(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              padding:
                  const EdgeInsets.symmetric(horizontal: 13, vertical: 4),
              decoration: BoxDecoration(
                color: selected
                    ? activeColor.withOpacity(0.14)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: IconTheme(
                data: IconThemeData(
                  color: selected ? activeColor : inactiveColor,
                  size: 23,
                ),
                child: icon,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.0,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? activeColor : inactiveColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _tabLabel(PageShape p) {
    if (p is ConnectionPage) return '我的设备';
    if (p is ServerPage) return '远程协助';
    if (p is ChatPage) return '消息';
    if (p is SettingsPage) return '我的';
    return p.title;
  }

  IconData _tabIcon(PageShape p) {
    if (p is ConnectionPage) return Icons.devices;
    if (p is ServerPage) return Icons.support_agent;
    if (p is SettingsPage) return Icons.person;
    return Icons.circle;
  }

  void _onTabTap(int index) {
    if (_selectedIndex == index) return;
    setState(() {
      _selectedIndex = index;
    });
    // close chat overlay when go chat page
    if (isChatPageCurrentTab) {
      gFFI.chatModel.hideChatIconOverlay();
      gFFI.chatModel.hideChatWindowOverlay();
      gFFI.chatModel.mobileClearClientUnread(
          gFFI.chatModel.currentKey.connId);
    }
  }

  Widget appTitle() {
    final currentUser = gFFI.chatModel.currentUser;
    final currentKey = gFFI.chatModel.currentKey;
    if (isChatPageCurrentTab &&
        currentUser != null &&
        currentKey.peerId.isNotEmpty) {
      final connected =
          gFFI.serverModel.clients.any((e) => e.id == currentKey.connId);
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Tooltip(
            message: currentKey.isOut
                ? translate('Outgoing connection')
                : translate('Incoming connection'),
            child: Icon(
              currentKey.isOut
                  ? Icons.call_made_rounded
                  : Icons.call_received_rounded,
            ),
          ),
          Expanded(
            child: Center(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "${currentUser.firstName}   ${currentUser.id}",
                  ),
                  if (connected)
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Color.fromARGB(255, 133, 246, 199)),
                    ).marginSymmetric(horizontal: 2),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Text(bind.mainGetAppNameSync());
  }
}

class WebHomePage extends StatelessWidget {
  final connectionPage =
      ConnectionPage(appBarActions: <Widget>[const WebSettingsPage()]);

  @override
  Widget build(BuildContext context) {
    stateGlobal.isInMainPage = true;
    handleUnilink(context);
    return Scaffold(
      // backgroundColor: MyTheme.grayBg,
      appBar: AppBar(
        centerTitle: true,
        title: Text("${bind.mainGetAppNameSync()} (Preview)"),
        actions: connectionPage.appBarActions,
      ),
      body: connectionPage,
    );
  }

  handleUnilink(BuildContext context) {
    if (webInitialLink.isEmpty) {
      return;
    }
    final link = webInitialLink;
    webInitialLink = '';
    final splitter = ["/#/", "/#", "#/", "#"];
    var fakelink = '';
    for (var s in splitter) {
      if (link.contains(s)) {
        var list = link.split(s);
        if (list.length < 2 || list[1].isEmpty) {
          return;
        }
        list.removeAt(0);
        fakelink = "rustdesk://${list.join(s)}";
        break;
      }
    }
    if (fakelink.isEmpty) {
      return;
    }
    final uri = Uri.tryParse(fakelink);
    if (uri == null) {
      return;
    }
    final args = urlLinkToCmdArgs(uri);
    if (args == null || args.isEmpty) {
      return;
    }
    bool isFileTransfer = false;
    bool isViewCamera = false;
    bool isTerminal = false;
    String? id;
    String? password;
    var loginMethod = '';
    for (int i = 0; i < args.length; i++) {
      switch (args[i]) {
        case '--connect':
        case '--play':
          id = args[i + 1];
          i++;
          break;
        case '--file-transfer':
          isFileTransfer = true;
          id = args[i + 1];
          i++;
          break;
        case '--view-camera':
          isViewCamera = true;
          id = args[i + 1];
          i++;
          break;
        case '--terminal':
          isTerminal = true;
          id = args[i + 1];
          i++;
          break;
        case '--terminal-admin':
          setEnvTerminalAdmin();
          isTerminal = true;
          id = args[i + 1];
          i++;
          break;
        case '--password':
          password = args[i + 1];
          i++;
          break;
        case '--request-approval':
          loginMethod = 'request-approval';
          break;
        default:
          break;
      }
    }
    if (id != null) {
      connect(context, id, 
        isFileTransfer: isFileTransfer, 
        isViewCamera: isViewCamera, 
        isTerminal: isTerminal,
        loginMethod: loginMethod,
        password: password);
    }
  }
}
