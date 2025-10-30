// lib/features/home/screens/main_screen.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import '../../../models/user_model.dart';
import '../../../notification_system/notifications_drawer.dart';
import '../../../providers/app_user_provider.dart';
import '../../../services/authorized_users_repo.dart';
import '../../../services/version_check_service.dart';
import '../../authentication/providers/user_provider.dart';
import '../../chat/chat_panel.dart';
import '../../courtneys_corner/providers/version_update_provider.dart';
import '../providers/recent_visits_provider.dart';
import '../screens/feedback/feedback_dialog.dart';
import '../screens/home/links/quick_links.dart';
import 'custom_app_bar.dart';
import 'custom_drawer.dart';
import 'navigation_bar.dart';
import 'screen_factory.dart';

final isHomeTabActiveProvider = StateProvider<bool>((ref) => false);
final isHelpTabActiveProvider = StateProvider<bool>((ref) => false);
final isClassScheduleTabActiveProvider = StateProvider<bool>((ref) => false);
final isAdminTabActiveProvider = StateProvider<bool>((ref) => false);
final isDirectoryTabActiveProvider = StateProvider<bool>((ref) => false);
final isMarketingBoardTabActiveProvider = StateProvider<bool>((ref) => false);

class MainScreen extends ConsumerStatefulWidget {
  final int initialIndex;

  const MainScreen({super.key, this.initialIndex = 0});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen>
    with SingleTickerProviderStateMixin {
  int _selectedIndex;
  int? _bottomNavIndex;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final ValueNotifier<int> _selectedIndexNotifier;

  bool _isChatListVisible = false;
  bool _isDesktopChatVisible = false;
  bool _isChatbotSelected = false;
  UserModel? _selectedUserForDesktopChat;
  bool _hasUpdatedLastActiveTime = false;

  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;
  late final ScreenFactory _screenFactory;

  static const int homeIndex = 0;
  static const int directoryIndex = 1;

  static const int chatListIndex = 2;
  static const int formsIndex = 3;
  static const int profileIndex = 4;
  static const int helpArticlesIndex = 5;
  static const int classConnectIndex = 6;
  static const int adminIndex = 7;
  static const int formSubmissionsIndex = 8;
  static const int flaggedSubmissionsIndex = 9;
  static const int maintenanceBoardIndex = 10;
  static const int marketingBoardIndex = 12;
  static const int classScheduleIndex = 13;
  static const int nflPoolIndex = 14;
  static const int hrBoardIndex = 15;
  static const int settingsIndex = 16;
  static const int developerBoardIndex = 17;

  late final List<int> _allBottomNavScreenIndices;

  List<int> get bottomNavScreenIndices {
    final user = ref.read(appUserProvider).user;
    final isBetaTester = user?.betaTester ?? false;

    return _allBottomNavScreenIndices.where((index) {
      if (index == chatListIndex && !isBetaTester) return false;
      return true;
    }).toList();
  }

  _MainScreenState()
      : _selectedIndex = 0,
        _selectedIndexNotifier = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();

    _allBottomNavScreenIndices = [
      homeIndex,
      directoryIndex,
      chatListIndex, // Keep it in the full list
      formsIndex,
      profileIndex,
      helpArticlesIndex,
      classConnectIndex,
      adminIndex,
      formSubmissionsIndex,
      flaggedSubmissionsIndex,
      maintenanceBoardIndex,
      marketingBoardIndex,
      classScheduleIndex,
      nflPoolIndex,
      hrBoardIndex,
      developerBoardIndex,
    ];

    _selectedIndex = widget.initialIndex;
    _selectedIndexNotifier.value = widget.initialIndex;
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    _screenFactory =
        ScreenFactory(selectedIndexNotifier: _selectedIndexNotifier);

    // Listen for changes to selectedIndexNotifier to handle navigation from widgets
    _selectedIndexNotifier.addListener(() {
      if (_selectedIndexNotifier.value != _selectedIndex) {
        _onItemTapped(_selectedIndexNotifier.value);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(isHomeTabActiveProvider.notifier).state =
          _selectedIndex == homeIndex;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _selectedIndexNotifier.dispose();
    super.dispose();
  }

  void _onItemTapped(int screenIndex, {bool closeDrawer = true}) {
    if (_selectedIndex == screenIndex) return;
    setState(() {
      _selectedIndex = screenIndex;
      int foundIndex = bottomNavScreenIndices.indexOf(screenIndex);
      _bottomNavIndex = foundIndex >= 0 ? foundIndex : null;
      _selectedIndexNotifier.value = screenIndex;
    });

    // Track recent visit
    ref.read(recentVisitsProvider.notifier).addVisit(screenIndex);

    ref.read(isHomeTabActiveProvider.notifier).state = screenIndex == homeIndex;
    ref.read(isHelpTabActiveProvider.notifier).state =
        screenIndex == helpArticlesIndex;
    ref.read(isClassScheduleTabActiveProvider.notifier).state =
        screenIndex == classScheduleIndex;
    ref.read(isAdminTabActiveProvider.notifier).state =
        screenIndex == adminIndex;
    ref.read(isDirectoryTabActiveProvider.notifier).state =
        screenIndex == directoryIndex;
    ref.read(isMarketingBoardTabActiveProvider.notifier).state =
        screenIndex == marketingBoardIndex;

    if (closeDrawer) {
      _scaffoldKey.currentState?.closeDrawer();
    }
  }

  bool isMobile(BuildContext context) {
    final platform = Theme.of(context).platform;
    final screenWidth = MediaQuery.of(context).size.width;
    return platform == TargetPlatform.android ||
        platform == TargetPlatform.iOS ||
        screenWidth < 600;
  }

  Future<void> _updateLastActiveTime(String email) async {
    try {
      final user = ref.read(userDataProvider).asData?.value;
      if (user == null) {
        print("❌ Cannot update lastActiveTime: user data not available");
        return;
      }

      print(
          "ℹ️ Updating lastActiveTime on main screen for: $email (UID: ${user.id})");

      // Use the AuthorizedUsersRepo to properly update both UID and legacy documents
      final userRepo = ref.read(authorizedUsersRepoProvider);
      await userRepo.upsertUserProfile(
        user.id, // Use UID as primary identifier
        {'lastActiveTime': FieldValue.serverTimestamp()},
        legacyEmailLower: email.toLowerCase(),
        businessId: 'courthouse_club_fitness',
      );

      print("✅ lastActiveTime updated successfully on main screen for $email");
    } catch (e) {
      print("❌ Error updating lastActiveTime on main screen: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final userDataAsync = ref.watch(userDataProvider);
    final user = ref.watch(appUserProvider).user;
    final isBetaTester = user?.betaTester ?? false;

    bool isHovered = false;
    double chatDrawerWidth =
        MediaQuery.of(context).size.width > 600 ? 600 : 390;

    return userDataAsync.when(
      data: (userData) {
        if (!_hasUpdatedLastActiveTime && userData != null) {
          _updateLastActiveTime(userData.email);
          _hasUpdatedLastActiveTime = true;
        }
        final bool isBetaTester = userData!.betaTester;
        final needsUpdateAsync = ref.watch(needsUpdateProvider);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (kIsWeb) {
            VersionCheckService.showSuccessToast(context);

            final needsUpdate = needsUpdateAsync.asData?.value ?? false;
            if (needsUpdate) {
              VersionCheckService.promptForManualUpdate(context);
            }
          }
        });

        return Scaffold(
          key: _scaffoldKey,
          appBar: CustomAppBar(
            onHomePressed: () => _onItemTapped(homeIndex),
            onMenuPressed: () => _scaffoldKey.currentState?.openDrawer(),
            onFeedbackPressed: () {
              showDialog(
                context: context,
                builder: (BuildContext context) => FeedbackDialog(),
              );
            },
            onNotificationsPressed: () =>
                _scaffoldKey.currentState?.openEndDrawer(),
            isMobile: isMobile(context),
          ),
          drawer: userData != null
              ? CustomDrawer(
                  userData: userData,
                  onItemTapped: _onItemTapped,
                  quickLinks: quickLinks,
                  homeIndex: homeIndex,
                  profileIndex: profileIndex,
                  helpArticlesIndex: helpArticlesIndex,
                  adminIndex: adminIndex,
                  classConnectIndex: classConnectIndex,
                  classScheduleIndex: classScheduleIndex,
                  formsIndex: formsIndex,
                  formSubmissionsIndex: formSubmissionsIndex,
                  flaggedSubmissionsIndex: flaggedSubmissionsIndex,
                  maintenanceBoardIndex: maintenanceBoardIndex,
                  marketingBoardIndex: marketingBoardIndex,
                  hrBoardIndex: hrBoardIndex,
                  settingsIndex: settingsIndex,
                  developerBoardIndex: developerBoardIndex,
                  isAdmin: userData.isAdmin,
                  isMobile: isMobile(context),
                  isMarketing: userData.isMarketing,
                  nflPoolIndex: nflPoolIndex,
                )
              : const Center(child: Text('Error: User data is null')),
          endDrawer: const NotificationsDrawer(),
          body: Stack(
            children: [
              IndexedStack(
                index: _selectedIndex,
                children: _screenFactory.buildScreens(
                  context,
                  onConversationSelected: (user) {
                    setState(() {
                      _selectedUserForDesktopChat = user;
                      _isDesktopChatVisible = true;
                      _isChatbotSelected = false;
                    });
                  },
                  onChatbotSelected: () {
                    setState(() {
                      _isChatbotSelected = true;
                      _isDesktopChatVisible = true;
                    });
                  },
                  isMobile: isMobile(context),
                  isBetaTester: isBetaTester,
                  onCourtneysCorner: () => _onItemTapped(helpArticlesIndex),
                ),
              ),
              // Courtney FAB for desktop
              if (!isMobile(context))
                Positioned(
                  bottom: 24,
                  right: 24,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: _isChatListVisible ? 0.0 : 1.0,
                    child: IgnorePointer(
                      ignoring: _isChatListVisible,
                      child: FloatingActionButton.extended(
                        heroTag: 'main_screen_chat_fab',
                        backgroundColor: Colors.blueGrey.withOpacity(0.7),
                        onPressed: () {
                          setState(() {
                            _isChatbotSelected = true; // Show Courtney
                          });
                          _toggleChatList();
                        },
                        icon: const Icon(Icons.chat_bubble_outline, size: 30),
                        label: Text(
                          "Chat",
                          style: TextStyle(
                            fontSize: 20,
                            fontFamily: GoogleFonts.poppins().fontFamily,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              if (!isMobile(context))
                ChatPanel(
                  isChatListVisible: _isChatListVisible,
                  isChatbotSelected: _isChatbotSelected,
                  isDesktopChatVisible: _isDesktopChatVisible,
                  chatDrawerWidth: chatDrawerWidth,
                  animationController: _animationController,
                  selectedUserForDesktopChat: _selectedUserForDesktopChat,
                  toggleChatList: _toggleChatList,
                  onConversationSelected: (UserModel user) {
                    setState(() {
                      _selectedUserForDesktopChat = user;
                      _isDesktopChatVisible = true;
                      _isChatbotSelected = false;
                    });
                  },
                  onChatbotSelected: () {
                    setState(() {
                      _isChatbotSelected = true;
                      _isDesktopChatVisible = true;
                    });
                  },
                  onBackToChatList: () {
                    setState(() {
                      _isDesktopChatVisible = false;
                      _isChatbotSelected = false;
                    });
                  },
                  onCourtneysCorner: () => _onItemTapped(helpArticlesIndex),
                  isBetaTester: isBetaTester,
                ),
            ],
          ),
          bottomNavigationBar: isMobile(context)
              ? CustomNavigationBar(
                  bottomNavIndex: _bottomNavIndex,
                  bottomNavScreenIndices: bottomNavScreenIndices,
                  onTabChange: _onItemTapped,
                  isBetaTester: isBetaTester, // 👈 add this
                )
              : null,
        );
      },
      loading: () => Center(
          child: SizedBox(
        height: 200,
        width: 200,
        child: Lottie.asset(
          'assets/lottie/cc_logo_spinner.json',
          repeat: true,
          animate: true,
        ),
      )),
      error: (error, stack) => Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Error loading user data: $error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red, fontSize: 16),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => ref.refresh(userDataProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleChatList() {
    if (_isChatListVisible) {
      _animationController.reverse();
      Future.delayed(const Duration(milliseconds: 300), () {
        setState(() {
          _isChatListVisible = false;
          _isDesktopChatVisible = false;
          _isChatbotSelected = false;
        });
      });
    } else {
      setState(() {
        _isChatListVisible = true;
      });
      _animationController.forward();
    }
  }
}
