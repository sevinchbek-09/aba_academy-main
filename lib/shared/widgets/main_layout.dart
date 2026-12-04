import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/app_responsive.dart';
import '../models/session_student.dart';
import '../providers/providers.dart';

class MainLayout extends ConsumerWidget {
  final Widget child;
  final String location;

  const MainLayout({
    super.key,
    required this.child,
    required this.location,
  });

  int _getSelectedIndex() {
    if (location.startsWith('/dashboard')) return 0;
    if (location.startsWith('/lessons')) return 1;
    if (location.startsWith('/teachers')) return 2;
    if (location.startsWith('/students')) return 3;
    if (location.startsWith('/assignments')) return 4;
    if (location.startsWith('/packages')) return 5;
    if (location.startsWith('/rooms')) return 6;
    if (location.startsWith('/sessions')) return 7;
    if (location.startsWith('/student-payments')) return 8;
    if (location.startsWith('/balances')) return 9;
    if (location.startsWith('/teacher-payments')) return 10;
    if (location.startsWith('/reports')) return 11;
    return 0;
  }

  void _onDestinationSelected(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        context.go('/lessons');
        break;
      case 2:
        context.go('/teachers');
        break;
      case 3:
        context.go('/students');
        break;
      case 4:
        context.go('/assignments');
        break;
      case 5:
        context.go('/packages');
        break;
      case 6:
        context.go('/rooms');
        break;
      case 7:
        context.go('/sessions');
        break;
      case 8:
        context.go('/student-payments');
        break;
      case 9:
        context.go('/balances');
        break;
      case 10:
        context.go('/teacher-payments');
        break;
      case 11:
        context.go('/reports');
        break;
    }
  }

  /// Mobil AppBar sarlavhasi — joriy sahifaga qarab.
  String _titleForLocation() {
    if (location.startsWith('/lessons')) return 'Darslar';
    if (location.startsWith('/teachers')) return 'O‘qituvchilar';
    if (location.startsWith('/students')) return 'O‘quvchilar';
    if (location.startsWith('/assignments')) return 'Biriktirishlar';
    if (location.startsWith('/packages')) return 'Dars paketlari';
    if (location.startsWith('/rooms')) return 'Xonalar';
    if (location.startsWith('/sessions')) return 'Mashg‘ulotlar';
    if (location.startsWith('/student-payments')) return 'To‘lovlar';
    if (location.startsWith('/balances')) return 'Balanslar';
    if (location.startsWith('/teacher-payments')) return 'O‘qituvchi haqi';
    if (location.startsWith('/reports')) return 'Hisobotlar';
    return 'ABA Academy';
  }

  /// Yorug'/qorong'i rejim almashtirgichi.
  ///
  /// Tanlov Firestore'da saqlanadi, shuning uchun boshqa qurilmada ham
  /// o'sha rejim ochiladi.
  Widget _themeToggle(BuildContext context, WidgetRef ref,
      {bool compact = false}) {
    final mode = ref.watch(themeModeProvider).asData?.value ?? ThemeMode.dark;
    final isDark = mode == ThemeMode.dark ||
        (mode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return IconButton(
      iconSize: compact ? 20 : 22,
      tooltip: isDark ? 'Yorug‘ rejim' : 'Qorong‘i rejim',
      icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
      onPressed: () async {
        final messenger = ScaffoldMessenger.of(context);
        try {
          await ref
              .read(themeControllerProvider)
              .setMode(isDark ? ThemeMode.light : ThemeMode.dark);
        } catch (_) {
          messenger.showSnackBar(const SnackBar(
            content: Text('Rejimni saqlab bo‘lmadi — internetni tekshiring.'),
          ));
        }
      },
    );
  }

  /// Dars tugab, yangi to'lov kutilayotgan yozuv paydo bo'lsa — bildirishnoma.
  ///
  /// Ilovaning istalgan sahifasida ishlaydi, chunki [MainLayout] barcha
  /// himoyalangan sahifalarni o'rab turadi.
  void _listenPendingPayments(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<List<SessionStudent>>>(
      pendingStudentPaymentsProvider,
      (previous, next) {
        final prevItems = previous?.asData?.value;
        final nextItems = next.asData?.value;
        // Birinchi yuklashda eski ro'yxat uchun xabar bermaymiz.
        if (prevItems == null || nextItems == null) return;

        final prevIds = prevItems.map((e) => e.id).toSet();
        final fresh =
            nextItems.where((e) => !prevIds.contains(e.id)).toList();
        if (fresh.isEmpty) return;

        final messenger = ScaffoldMessenger.of(context);
        final router = GoRouter.of(context);

        WidgetsBinding.instance.addPostFrameCallback((_) {
          messenger.showSnackBar(SnackBar(
            backgroundColor: const Color(0xFFB45309),
            duration: const Duration(seconds: 8),
            content: Text(
              fresh.length == 1
                  ? '${fresh.first.lessonNameSnapshot.isEmpty ? "Dars" : fresh.first.lessonNameSnapshot} tugadi — '
                      '${fresh.first.studentNameSnapshot} uchun to‘lovni qabul qiling'
                  : '${fresh.length} ta o‘quvchidan to‘lov qabul qilinishi kerak',
            ),
            action: SnackBarAction(
              label: 'Qabul qilish',
              textColor: Colors.white,
              onPressed: () => router.go('/student-payments'),
            ),
          ));
        });
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = _getSelectedIndex();
    final isDesktop = AppResponsive.isDesktop(context);

    // To'lov kutayotgan o'quvchilar — menyudagi belgi va bildirishnoma uchun.
    final pendingCount =
        ref.watch(pendingStudentPaymentsProvider).asData?.value.length ?? 0;
    _listenPendingPayments(context, ref);

    final destinations = [
      NavigationRailDestination(
          icon: Icon(Icons.dashboard_outlined),
          selectedIcon: Icon(Icons.dashboard),
          label: Text('Bosh sahifa')),
      NavigationRailDestination(
          icon: Icon(Icons.menu_book_outlined),
          selectedIcon: Icon(Icons.menu_book),
          label: Text('Darslar')),
      NavigationRailDestination(
          icon: Icon(Icons.school_outlined),
          selectedIcon: Icon(Icons.school),
          label: Text('O‘qituvchilar')),
      NavigationRailDestination(
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: Text('O‘quvchilar')),
      NavigationRailDestination(
          icon: Icon(Icons.assignment_ind_outlined),
          selectedIcon: Icon(Icons.assignment_ind),
          label: Text('Biriktirishlar')),
      NavigationRailDestination(
          icon: Icon(Icons.card_membership_outlined),
          selectedIcon: Icon(Icons.card_membership),
          label: Text('Paketlar')),
      NavigationRailDestination(
          icon: Icon(Icons.meeting_room_outlined),
          selectedIcon: Icon(Icons.meeting_room),
          label: Text('Xonalar')),
      NavigationRailDestination(
          icon: Icon(Icons.event_note_outlined),
          selectedIcon: Icon(Icons.event_note),
          label: Text('Mashg‘ulotlar')),
      NavigationRailDestination(
          icon: Badge.count(
            count: pendingCount,
            isLabelVisible: pendingCount > 0,
            child: const Icon(Icons.payments_outlined),
          ),
          selectedIcon: Badge.count(
            count: pendingCount,
            isLabelVisible: pendingCount > 0,
            child: const Icon(Icons.payments),
          ),
          label: const Text('O‘quvchi To‘lovlari')),
      const NavigationRailDestination(
          icon: Icon(Icons.account_balance_outlined),
          selectedIcon: Icon(Icons.account_balance),
          label: Text('Balanslar')),
      const NavigationRailDestination(
          icon: Icon(Icons.account_balance_wallet_outlined),
          selectedIcon: Icon(Icons.account_balance_wallet),
          label: Text('O‘qituvchi Hali')),
      const NavigationRailDestination(
          icon: Icon(Icons.bar_chart_outlined),
          selectedIcon: Icon(Icons.bar_chart),
          label: Text('Hisobotlar')),
    ];

    if (isDesktop) {
      return Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            return Row(
              children: [
                SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: NavigationRail(
                        selectedIndex: selectedIndex,
                        onDestinationSelected: (idx) =>
                            _onDestinationSelected(context, idx),
                        labelType: NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            children: [
                              const Icon(Icons.auto_stories,
                                  size: 36, color: Color(0xFF4F46E5)),
                              const SizedBox(height: 8),
                              const Text('ABA Academy',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold, fontSize: 14)),
                            ],
                          ),
                        ),
                        trailing: Expanded(
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 16),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _themeToggle(context, ref),
                                  const SizedBox(height: 4),
                                  IconButton(
                                    icon: const Icon(Icons.logout,
                                        color: Colors.redAccent),
                                    tooltip: 'Tizimdan chiqish',
                                    onPressed: () async {
                                      await ref
                                          .read(firebaseAuthProvider)
                                          .signOut();
                                      if (context.mounted) {
                                        context.go('/login');
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        destinations: destinations,
                      ),
                    ),
                  ),
                ),
                const VerticalDivider(thickness: 1, width: 1),
                Expanded(child: child),
              ],
            );
          }
        ),
      );
    }

    // Telefondagi pastki menyu: eng ko'p ishlatiladigan 5 ta bo'lim.
    int getBottomNavIndex() {
      if (location.startsWith('/sessions')) return 1;
      if (location.startsWith('/student-payments')) return 2;
      if (location.startsWith('/balances')) return 3;
      if (location.startsWith('/reports')) return 4;
      return 0;
    }

    // Ichki sahifada (masalan `/sessions/new`) o'sha sahifaning o'z AppBar'i
    // "orqaga" tugmasi bilan ko'rsatiladi — ikkita panel kerak emas.
    final isSubPage =
        location.split('/').where((s) => s.isNotEmpty).length > 1;

    // Mobil ko'rinish: Drawer + Material 3 NavigationBar.
    return Scaffold(
      appBar: isSubPage
          ? null
          : AppBar(
        toolbarHeight: 52,
        titleSpacing: 4,
        title: Text(_titleForLocation(),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
        actions: [
          if (location.startsWith('/sessions')) ...[
            IconButton(
              icon: const Icon(Icons.refresh, size: 20),
              tooltip: 'Kalendarni Yangilash',
              onPressed: () {
                final uid = ref.read(firebaseAuthProvider).currentUser?.uid ?? 'system_admin';
                ref.read(sessionStatusAutomationServiceProvider).runCheck(uid);
              },
            ),
            IconButton(
              icon: const Icon(Icons.add, size: 20),
              tooltip: 'Yangi Mashg‘ulot',
              onPressed: () => context.push('/sessions/new'),
            ),
          ],
          _themeToggle(context, ref, compact: true),
          const SizedBox(width: 4),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(color: Color(0xFF4F46E5)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.auto_stories, size: 40, color: Colors.white),
                  SizedBox(height: 12),
                  Text('ABA Academy',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  Text('Boshqaruv Tizimi',
                      style: TextStyle(color: Colors.white70, fontSize: 14)),
                ],
              ),
            ),
            for (int i = 0; i < destinations.length; i++)
              ListTile(
                leading: destinations[i].icon,
                title: destinations[i].label,
                selected: selectedIndex == i,
                onTap: () {
                  Navigator.pop(context);
                  _onDestinationSelected(context, i);
                },
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.redAccent),
              title: const Text('Tizimdan chiqish', style: TextStyle(color: Colors.redAccent)),
              onTap: () async {
                Navigator.pop(context);
                await ref.read(firebaseAuthProvider).signOut();
                if (context.mounted) context.go('/login');
              },
            ),
          ],
        ),
      ),
      // iPhone'dagi "home indicator" ostiga kontent tushib ketmasligi uchun.
      body: SafeArea(top: false, child: child),
      bottomNavigationBar: NavigationBar(
        selectedIndex: getBottomNavIndex(),
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              context.go('/dashboard');
            case 1:
              context.go('/sessions');
            case 2:
              context.go('/student-payments');
            case 3:
              context.go('/balances');
            case 4:
              context.go('/reports');
          }
        },
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Asosiy',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note),
            label: 'Darslar',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: pendingCount,
              isLabelVisible: pendingCount > 0,
              child: const Icon(Icons.payments_outlined),
            ),
            selectedIcon: Badge.count(
              count: pendingCount,
              isLabelVisible: pendingCount > 0,
              child: const Icon(Icons.payments),
            ),
            label: 'To‘lovlar',
          ),
          const NavigationDestination(
            icon: Icon(Icons.account_balance_outlined),
            selectedIcon: Icon(Icons.account_balance),
            label: 'Balans',
          ),
          const NavigationDestination(
            icon: Icon(Icons.bar_chart_outlined),
            selectedIcon: Icon(Icons.bar_chart),
            label: 'Hisobot',
          ),
        ],
      ),
    );
  }
}
