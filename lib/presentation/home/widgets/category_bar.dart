import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:xurmo/core/constants/app_colors.dart';
import 'package:xurmo/core/localization/app_strings.dart';
import 'package:xurmo/core/constants/app_text_styles.dart';
import 'package:xurmo/core/theme/app_theme.dart';
import 'package:xurmo/core/utils/haptics.dart';

/// The horizontal row of category chips.
///
/// It owns its scroll controller instead of taking one. The home page shows
/// this bar twice — inside the meal list and as the sticky overlay — and
/// ScrollablePositionedList builds its items twice while it animates, so a
/// controller passed in from outside ended up attached to several lists at
/// once and tripped the "attached to multiple scroll views" assertion. Each
/// bar now scrolls itself, and keeping the selected chip centred is its own
/// job: it reacts to [selectedCategory] changing.
class CategoryBar extends StatefulWidget {
  final List<String> categories;
  final String selectedCategory;
  final Function(String) onCategoryTap;

  const CategoryBar({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.onCategoryTap,
  });

  @override
  State<CategoryBar> createState() => _CategoryBarState();
}

class _CategoryBarState extends State<CategoryBar> {
  final ScrollController _scrollController = ScrollController();

  /// Sits on whichever chip is selected, so the bar can centre it by
  /// measurement rather than guessing at chip widths.
  final GlobalKey _selectedChipKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    // The list has no clients until it has laid out once.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerSelected(animate: false);
    });
  }

  @override
  void didUpdateWidget(CategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedCategory != widget.selectedCategory ||
        !listEquals(oldWidget.categories, widget.categories)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _centerSelected());
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Brings the selected chip to the middle of the bar.
  void _centerSelected({bool animate = true}) {
    if (!mounted || !_scrollController.hasClients) return;

    final duration = animate ? const Duration(milliseconds: 300) : Duration.zero;

    final chipContext = _selectedChipKey.currentContext;
    final chipBox = chipContext?.findRenderObject();
    if (chipBox != null && _scrollController.positions.length == 1) {
      // Scroll *this* bar only. Scrollable.ensureVisible would walk up and
      // scroll every enclosing Scrollable too, and the home page nests this
      // bar inside a vertical ScrollablePositionedList — so asking for
      // alignment 0.5 would also drag the vertical list until the chip sat
      // mid-page, pulling the header off the top of the screen.
      _scrollController.position.ensureVisible(
        chipBox,
        alignment: 0.5,
        duration: duration,
        curve: Curves.easeOut,
      );
      return;
    }

    // The chip is too far off screen to have been built, so fall back to an
    // estimate from the average chip width.
    final index = widget.categories.indexOf(widget.selectedCategory);
    if (index < 0 || _scrollController.positions.length != 1) return;

    const chipWidth = 120.0;
    const spacing = 10.0;
    const horizontalPadding = 16.0;
    final barWidth = _scrollController.position.viewportDimension;
    final target = (index * (chipWidth + spacing)) -
        (barWidth / 2) +
        (chipWidth / 2) +
        horizontalPadding;
    final offset = target.clamp(0.0, _scrollController.position.maxScrollExtent);

    if (animate) {
      _scrollController.animateTo(offset, duration: duration, curve: Curves.easeOut);
    } else {
      _scrollController.jumpTo(offset);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SizedBox(
        height: 60,
        child: ListView.builder(
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6),
          itemCount: widget.categories.length,
          itemBuilder: (context, index) {
            final category = widget.categories[index];
            final isSelected = widget.selectedCategory == category;

            return GestureDetector(
              key: isSelected ? _selectedChipKey : null,
              onTap: () {
                Haptics.selection();
                widget.onCategoryTap(category);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                margin: const EdgeInsets.only(right: AppTheme.spaceSm + 2),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceMd + 2,
                  vertical: AppTheme.spaceSm + 4,
                ),
                decoration: BoxDecoration(
                  // Unselected chips sit on the alt surface with no shadow:
                  // only the selected one is raised, so the row has a single
                  // focal point instead of a wall of floating cards.
                  color: isSelected ? AppColors.primary : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                  boxShadow: isSelected ? AppTheme.cardShadow : null,
                ),
                child: Center(
                  child: Text(
                    category == 'All' ? context.tr('all') : category,
                    style: AppTextStyles.categoryChip.copyWith(
                      color: isSelected
                          ? AppColors.onPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
