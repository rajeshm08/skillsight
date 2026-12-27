// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../models/demo_job.dart';
import '../theme/app_theme.dart';

class AppDestination {
  const AppDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.title,
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onSignOut,
    required this.child,
  });

  final String title;
  final List<AppDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Future<void> Function() onSignOut;
  final Widget child;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  Future<void> _signOut() async {
    try {
      await widget.onSignOut();
    } catch (error, stackTrace) {
      debugPrint('Sign out error: $error');
      debugPrintStack(stackTrace: stackTrace, label: 'Sign out stack');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to sign out. Please retry.')),
      );
    }
  }

  Future<void> _showMore(BuildContext context) async {
    final options = widget.destinations
        .asMap()
        .entries
        .where((entry) => entry.key >= 4)
        .toList();
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: options
              .map(
                (entry) => ListTile(
                  leading: Icon(entry.value.icon),
                  title: Text(entry.value.label),
                  onTap: () => Navigator.pop(context, entry.key),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (!mounted || selected == null) {
      return;
    }
    widget.onDestinationSelected(selected);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 800;
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.title),
            actions: [
              IconButton(
                key: const ValueKey('app-sign-out'),
                tooltip: 'Sign out',
                onPressed: _signOut,
                icon: const Icon(Icons.logout),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Row(
            children: [
              if (wide) _sidebar(),
              if (wide) const VerticalDivider(width: 1),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: widget.child,
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: widget.destinations.length <= 4
                      ? widget.selectedIndex
                      : widget.selectedIndex < 4
                      ? widget.selectedIndex
                      : 4,
                  onDestinationSelected: (index) {
                    if (widget.destinations.length > 4 && index == 4) {
                      _showMore(context);
                    } else {
                      widget.onDestinationSelected(index);
                    }
                  },
                  destinations: widget.destinations.length <= 4
                      ? widget.destinations
                            .map(
                              (destination) => NavigationDestination(
                                icon: Icon(destination.icon),
                                selectedIcon: Icon(destination.selectedIcon),
                                label: destination.label,
                              ),
                            )
                            .toList()
                      : [
                          ...widget.destinations
                              .take(4)
                              .map(
                                (destination) => NavigationDestination(
                                  icon: Icon(destination.icon),
                                  selectedIcon: Icon(destination.selectedIcon),
                                  label: destination.label,
                                ),
                              ),
                          const NavigationDestination(
                            icon: Icon(Icons.more_horiz),
                            label: 'More',
                          ),
                        ],
                ),
        );
      },
    );
  }

  Widget _sidebar() {
    return SizedBox(
      width: 248,
      child: ColoredBox(
        color: AppColors.sidebar,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 24, 16, 24),
              child: Row(
                children: [
                  Icon(Icons.insights, color: AppColors.primary),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'SkillSight AI',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: widget.destinations.asMap().entries.map((entry) {
                  final selected = entry.key == widget.selectedIndex;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      type: MaterialType.transparency,
                      child: ListTile(
                        selected: selected,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        selectedTileColor: AppColors.primary.withValues(
                          alpha: 0.09,
                        ),
                        leading: Icon(
                          selected
                              ? entry.value.selectedIcon
                              : entry.value.icon,
                          color: selected ? AppColors.primary : AppColors.muted,
                        ),
                        title: Text(
                          entry.value.label,
                          style: TextStyle(
                            color: selected
                                ? AppColors.primary
                                : AppColors.text,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        onTap: () => widget.onDestinationSelected(entry.key),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 12,
        spacing: 16,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                if (subtitle case final subtitle?) ...[
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.muted),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.title,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (title != null) ...[
              Text(title!, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class SkillBadge extends StatelessWidget {
  const SkillBadge({
    super.key,
    required this.label,
    this.level,
    this.score,
    this.method,
    this.selfClaimed = false,
  });

  final String label;
  final String? level;
  final int? score;
  final String? method;
  final bool selfClaimed;

  @override
  Widget build(BuildContext context) {
    final color = selfClaimed
        ? AppColors.muted
        : score != null && score! >= 70
        ? AppColors.pass
        : score != null && score! >= 40
        ? AppColors.partial
        : AppColors.fail;
    final badgeText = selfClaimed
        ? 'Self-claimed'
        : method == 'practical'
        ? 'Verified (practical)'
        : 'Verified (MCQ)';
    return Chip(
      avatar: Icon(
        selfClaimed ? Icons.auto_awesome_outlined : Icons.verified_outlined,
        size: 16,
        color: color,
      ),
      label: Text(
        '$label${score == null ? '' : ' · $score'}'
        '${level == null ? '' : ' · $level'} · $badgeText',
      ),
      side: BorderSide(color: color.withValues(alpha: 0.35)),
      backgroundColor: color.withValues(alpha: 0.06),
    );
  }
}

class SkillMeter extends StatelessWidget {
  const SkillMeter({super.key, required this.label, required this.score});

  final String label;
  final int score;

  @override
  Widget build(BuildContext context) {
    final clamped = score.clamp(0, 100);
    final color = clamped >= 70
        ? AppColors.pass
        : clamped >= 40
        ? AppColors.partial
        : AppColors.fail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label)),
            Text('$clamped/100', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: clamped / 100,
            minHeight: 8,
            color: color,
            backgroundColor: AppColors.border,
          ),
        ),
      ],
    );
  }
}

class MatchRing extends StatelessWidget {
  const MatchRing({super.key, required this.percent, this.size = 68});

  final int? percent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final value = percent?.clamp(0, 100);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: value == null ? 0 : value / 100,
            strokeWidth: 5,
            backgroundColor: AppColors.border,
            color: AppColors.primary,
          ),
          Text(
            value == null ? '—' : '$value%',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ],
      ),
    );
  }
}

class JobCard extends StatelessWidget {
  const JobCard({
    super.key,
    required this.job,
    required this.matchPercent,
    required this.matchedSkills,
    required this.missingSkills,
    required this.onApply,
    required this.onPrepare,
    this.matchLabel = 'skill match',
  });

  final DemoJob job;
  final int? matchPercent;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final VoidCallback onApply;
  final VoidCallback onPrepare;
  final String matchLabel;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      job.title,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text('${job.company} · ${job.location} · ${job.type}'),
                    if (job.stipendOrSalary.isNotEmpty)
                      Text(
                        job.stipendOrSalary,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              MatchRing(percent: matchPercent, size: 60),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            matchPercent == null
                ? 'Skills not listed'
                : '$matchPercent% $matchLabel',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (matchedSkills.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Met:'),
                ...matchedSkills.map(
                  (skill) => Chip(
                    label: Text(skill),
                    backgroundColor: AppColors.pass.withValues(alpha: 0.08),
                    side: BorderSide(
                      color: AppColors.pass.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (missingSkills.isNotEmpty) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text('Missing:'),
                ...missingSkills.map(
                  (skill) => Chip(
                    label: Text(skill),
                    backgroundColor: AppColors.partial.withValues(alpha: 0.08),
                    side: BorderSide(
                      color: AppColors.partial.withValues(alpha: 0.2),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Text(job.description),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(onPressed: onApply, child: const Text('Apply')),
              OutlinedButton(
                onPressed: onPrepare,
                child: const Text('How do I get ready?'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.message,
    this.icon = Icons.inbox_outlined,
  });

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: AppColors.muted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.fail, size: 36),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class LoadingSkeleton extends StatelessWidget {
  const LoadingSkeleton({super.key, this.count = 3});

  final int count;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight.isFinite
            ? (constraints.maxHeight - 48).clamp(0.0, double.infinity)
            : double.infinity;
        var visibleCount = 0;
        var usedHeight = 0.0;
        for (var index = 0; index < count; index++) {
          final itemHeight = index == 0 ? 56.0 : 112.0;
          if (usedHeight + itemHeight + 16 > availableHeight) {
            break;
          }
          usedHeight += itemHeight + 16;
          visibleCount++;
        }
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: List<Widget>.generate(
                  visibleCount,
                  (index) => Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Container(
                      height: index == 0 ? 56 : 112,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        border: Border.all(color: AppColors.border),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(20),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: index == 0 ? 0.5 : 0.8,
                        child: Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
