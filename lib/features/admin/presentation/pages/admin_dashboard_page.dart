import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/error_retry.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/core/di/injection.dart';
import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/features/admin/domain/entities/admin_summary.dart';
import 'package:ulin/features/admin/presentation/cubit/admin_summary_cubit.dart';
import 'package:ulin/features/admin/presentation/widgets/admin_widgets.dart';
import 'package:ulin/features/auth/presentation/bloc/auth_bloc.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage>
    with SingleTickerProviderStateMixin {
  final AdminSummaryCubit _cubit = getIt<AdminSummaryCubit>();
  late final AnimationController _intro;
  late final List<CurvedAnimation> _steps;

  @override
  void initState() {
    super.initState();
    _cubit.load();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _steps = List.generate(5, (index) {
      final start = index * 0.12;
      return CurvedAnimation(
        parent: _intro,
        curve: Interval(
          start,
          math.min(start + 0.45, 1.0),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  @override
  void dispose() {
    for (final step in _steps) {
      step.dispose();
    }
    _intro.dispose();
    _cubit.close();
    super.dispose();
  }

  Widget _reveal(int index, Widget child) {
    final animation = _steps[index];

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.15),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    );
  }

  Future<void> _openAddDestination() async {
    final created = await context.push<bool>('/admin/destinations/new');
    if (created == true) _cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final name = context.select(
      (AuthBloc bloc) => bloc.state.user?.displayName ?? 'Admin',
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: WarnaApp.wrBody,
        body: BlocBuilder<AdminSummaryCubit, RequestState<AdminSummary>>(
          bloc: _cubit,
          builder: (context, state) {
            final summary = state.data;

            String value(int? number) {
              if (number != null) return '$number';
              return state.isLoading ? '...' : '-';
            }

            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _reveal(
                    0,
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _Header(topInset: topInset, name: name),
                        Positioned(
                          left: 20,
                          right: 20,
                          bottom: -48,
                          child: _reveal(
                            1,
                            Row(
                              children: [
                                Expanded(
                                  child: _StatCard(
                                    icon: Icons.place_rounded,
                                    value: value(summary?.destinations),
                                    label: 'Destinations',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: _StatCard(
                                    icon: Icons.people_alt_rounded,
                                    value: value(summary?.users),
                                    label: 'Users',
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: _StatCard(
                                    icon: Icons.confirmation_number_rounded,
                                    value: 'Soon',
                                    label: 'Bookings',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 48 + 24),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (state.status == RequestStatus.failure)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: ErrorRetry(
                              message:
                                  state.message ??
                                  'Failed to load the summary.',
                              onRetry: _cubit.load,
                            ),
                          ),

                        _reveal(2, _QuickAction(onTap: _openAddDestination)),

                        const SizedBox(height: 24),

                        _reveal(
                          3,
                          const AdminSectionTitle(
                            'Manage data',
                            icon: Icons.dashboard_customize_rounded,
                          ),
                        ),

                        const SizedBox(height: 12),

                        _reveal(
                          4,
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.95,
                            children: [
                              _ManageTile(
                                icon: Icons.place_rounded,
                                title: 'Destinations',
                                subtitle: 'Add places',
                                onTap: _openAddDestination,
                              ),
                              const _ManageTile(
                                icon: Icons.hotel_rounded,
                                title: 'Hotels',
                                subtitle: 'Rooms and rates',
                              ),
                              const _ManageTile(
                                icon: Icons.train_rounded,
                                title: 'Trains',
                                subtitle: 'Routes and schedules',
                              ),
                              const _ManageTile(
                                icon: Icons.directions_bus_rounded,
                                title: 'Bus',
                                subtitle: 'Routes and fares',
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final double topInset;
  final String name;

  const _Header({required this.topInset, required this.name});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(36)),
      child: Container(
        width: double.infinity,
        height: topInset + 210,
        color: WarnaApp.wrGreen3,
        child: Stack(
          children: [
            const Positioned(top: -50, right: -40, child: _Circle(190, 0.10)),
            const Positioned(top: 70, left: -50, child: _Circle(140, 0.07)),
            const Positioned(bottom: -30, right: 60, child: _Circle(90, 0.08)),
            Padding(
              padding: EdgeInsets.fromLTRB(20, topInset + 16, 12, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: WarnaApp.wrWhite.withValues(alpha: 0.2),
                        ),
                        child: Icon(
                          Icons.admin_panel_settings_rounded,
                          color: WarnaApp.wrWhite,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextCustom(
                              'Welcome back,',
                              fontSize: 12,
                              color: WarnaApp.wrWhite.withValues(alpha: 0.8),
                            ),
                            TextCustom(
                              name,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: WarnaApp.wrWhite,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => context.read<AuthBloc>().add(
                          const AuthLogoutRequested(),
                        ),
                        icon: Icon(
                          Icons.logout_rounded,
                          color: WarnaApp.wrWhite,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 800),
                    curve: Curves.elasticOut,
                    builder: (context, scale, child) => Transform.scale(
                      scale: scale,
                      alignment: Alignment.centerLeft,
                      child: child,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: WarnaApp.wrWhite.withValues(alpha: 0.18),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 16,
                            color: WarnaApp.wrWhite,
                          ),
                          const SizedBox(width: 6),
                          TextCustom(
                            'Administrator',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: WarnaApp.wrWhite,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  final double size;
  final double alpha;

  const _Circle(this.size, this.alpha);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: WarnaApp.wrWhite.withValues(alpha: alpha),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WarnaApp.wrWhite,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: WarnaApp.wrBlack.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: WarnaApp.wrGreen3.withValues(alpha: 0.12),
            ),
            child: Icon(icon, size: 20, color: WarnaApp.wrGreen3),
          ),
          const SizedBox(height: 10),
          TextCustom(value, fontSize: 18, fontWeight: FontWeight.w600),
          TextCustom(
            label,
            fontSize: 11,
            color: WarnaApp.wrBlack.withValues(alpha: 0.5),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final VoidCallback onTap;

  const _QuickAction({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: WarnaApp.wrGreen3.withValues(alpha: 0.35),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: Container(
            width: double.infinity,
            color: WarnaApp.wrGreen3,
            child: Stack(
              children: [
                const Positioned(
                  right: -24,
                  bottom: -34,
                  child: _Circle(110, 0.10),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: WarnaApp.wrWhite.withValues(alpha: 0.18),
                        ),
                        child: Icon(
                          Icons.add_location_alt_rounded,
                          color: WarnaApp.wrWhite,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextCustom(
                              'Add new destination',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: WarnaApp.wrWhite,
                            ),
                            const SizedBox(height: 2),
                            TextCustom(
                              'Upload a cover and gallery photos',
                              fontSize: 12,
                              color: WarnaApp.wrWhite.withValues(alpha: 0.8),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.arrow_forward_rounded,
                        color: WarnaApp.wrWhite,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ManageTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ManageTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  bool get _enabled => onTap != null;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: _enabled ? 1 : 0.65,
      child: GestureDetector(
        onTap: onTap,
        child: AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: WarnaApp.wrGreen3.withValues(alpha: 0.12),
                ),
                child: Icon(icon, color: WarnaApp.wrGreen3),
              ),
              const SizedBox(height: 12),
              TextCustom(title, fontSize: 15, fontWeight: FontWeight.w600),
              const SizedBox(height: 2),
              TextCustom(
                subtitle,
                fontSize: 11,
                color: WarnaApp.wrBlack.withValues(alpha: 0.5),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: _enabled
                      ? WarnaApp.wrGreen3.withValues(alpha: 0.12)
                      : WarnaApp.wrBlack.withValues(alpha: 0.06),
                ),
                child: TextCustom(
                  _enabled ? 'Open' : 'Still in development',
                  fontSize: 9,
                  fontWeight: FontWeight.w500,
                  color: _enabled
                      ? WarnaApp.wrGreen3
                      : WarnaApp.wrBlack.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
