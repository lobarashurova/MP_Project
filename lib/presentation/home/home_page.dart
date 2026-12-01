import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:flutter/cupertino.dart';
import 'package:xurmo/core/constants/app_colors.dart';
import 'package:xurmo/core/widgets/state_view.dart';
import 'package:xurmo/presentation/home/providers/home_provider.dart';
import 'package:xurmo/presentation/home/widgets/banner_widget.dart';
import 'package:xurmo/presentation/home/widgets/category_bar.dart';
import 'package:xurmo/presentation/home/widgets/home_header.dart';
import 'package:xurmo/presentation/home/widgets/meal_card.dart';
import 'package:xurmo/presentation/home/widgets/meal_card_shimmer.dart';
import 'package:xurmo/presentation/home/widgets/search_bar_widget.dart';
import 'package:xurmo/presentation/home/category_page.dart';

import '../favorites/provider/favorites_provider.dart';

import 'package:xurmo/data/models/meal_model.dart';

import './product_detail_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late ItemScrollController _itemScrollController;
  late ItemPositionsListener _itemPositionsListener;
  late ScrollController _categoryScrollController;
  late ScrollController _stickyCategoryScrollController;
  bool _isBarSticky = false;
  static const _categoryBarIndex = 3;
  static const _firstMealIndex = 4;

  @override
  void initState() {
    super.initState();
    _itemScrollController = ItemScrollController();
    _itemPositionsListener = ItemPositionsListener.create();
    _categoryScrollController = ScrollController();
    _stickyCategoryScrollController = ScrollController();
    _itemPositionsListener.itemPositions.addListener(_onScroll);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HomeProvider>().loadMeals();
      context.read<FavoritesProvider>().loadFavorites();
    });
  }

  void _scrollCategoryBarTo(int index) {
    const chipWidth = 120.0;
    const spacing = 12.0;
    const horizontalPadding = 16.0;
    final screenWidth = MediaQuery.of(context).size.width;
    final targetOffset =
        (index * (chipWidth + spacing)) -
        (screenWidth / 2) +
        (chipWidth / 2) +
        horizontalPadding;

    for (final controller in [
      _categoryScrollController,
      _stickyCategoryScrollController,
    ]) {
      if (!controller.hasClients) continue;
      controller.animateTo(
        targetOffset.clamp(0.0, controller.position.maxScrollExtent),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _onScroll() {
    if (!mounted) return;
    // The listener also reports cached/offscreen items, in no guaranteed order.
    final positions =
        _itemPositionsListener.itemPositions.value
            .where(
              (item) => item.itemTrailingEdge > 0 && item.itemLeadingEdge < 1,
            )
            .toList()
          ..sort((a, b) => a.index.compareTo(b.index));
    if (positions.isEmpty) return;

    final first = positions.first;
    final isBarSticky =
        first.index > _categoryBarIndex ||
        (first.index == _categoryBarIndex && first.itemLeadingEdge < 0);
    if (_isBarSticky != isBarSticky) {
      setState(() => _isBarSticky = isBarSticky);
    }

    final provider = context.read<HomeProvider>();
    if (provider.isLoading) return;
    // Follow the actual displayed row, including menus with interleaved categories.
    final mealIndex = (first.index - _firstMealIndex) * 2;
    final currentCategory =
        mealIndex >= 0 && mealIndex < provider.meals.length
            ? provider.meals[mealIndex].category
            : 'All';
    if (provider.visibleCategory != currentCategory) {
      provider.setVisibleCategory(currentCategory);
      _scrollCategoryBarTo(provider.categories.indexOf(currentCategory));
    }
  }

  void _scrollToCategory(String category) {
    if (category != 'All') {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CategoryPage(initialCategory: category),
        ),
      );
      return;
    }

    final provider = context.read<HomeProvider>();
    if (!_itemScrollController.isAttached) return;
    _itemScrollController.scrollTo(
      index: _firstMealIndex,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOutCubic,
    );
    provider.setSelectedCategory(category);
  }

  @override
  void dispose() {
    _itemPositionsListener.itemPositions.removeListener(_onScroll);
    _categoryScrollController.dispose();
    _stickyCategoryScrollController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    // A failed refresh surfaces through the OfflineNotice banner below, which
    // reads provider.failure directly, so there is nothing to report here.
    await context.read<HomeProvider>().refreshProducts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer<HomeProvider>(
        builder: (context, provider, child) {
          // Nothing to show and the load failed — offer a real way out.
          if (provider.hasBlockingError) {
            return _buildMessageScreen(
              StateView.error(error: provider.failure, onRetry: provider.retry),
            );
          }

          // Load succeeded but the menu came back empty.
          if (provider.isEmpty) {
            return _buildMessageScreen(
              StateView.empty(
                icon: CupertinoIcons.square_list,
                title: 'No meals yet',
                message:
                    "Our menu is empty right now. Pull down or tap below to check again.",
                actionLabel: 'Refresh',
                onAction: provider.retry,
              ),
            );
          }

          return _buildMealList(provider);
        },
      ),
    );
  }

  /// Full-screen empty/error layout that keeps the header for context.
  Widget _buildMessageScreen(Widget stateView) {
    return SafeArea(
      child: Column(
        children: [
          const HomeHeader(),
          const SearchBarWidget(),
          const SizedBox(height: 8),
          Expanded(child: stateView),
        ],
      ),
    );
  }

  Widget _buildMealList(HomeProvider provider) {
    final allMeals = provider.meals;
    final itemCount =
        provider.isLoading ? 14 : (allMeals.length + 1) ~/ 2 + _firstMealIndex;

    return SafeArea(
      child: Column(
        children: [
          const HomeHeader(),
          const SearchBarWidget(),
          // Cached meals are on screen but the refresh failed: inform the user
          // without blocking what they can already see.
          if (provider.isShowingStaleData)
            OfflineNotice(
              message:
                  provider.isOffline
                      ? "You're offline — showing saved meals."
                      : provider.failure!.message,
              onRetry: provider.isRefreshing ? null : _onRefresh,
            ),
          Expanded(
            key: const ValueKey('home-meal-list'),
            child: Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _onRefresh,
                  color: AppColors.primary,
                  child: ScrollablePositionedList.builder(
                    itemScrollController: _itemScrollController,
                    itemPositionsListener: _itemPositionsListener,
                    itemCount: itemCount,
                    physics: const AlwaysScrollableScrollPhysics(),
                    itemBuilder: (context, index) {
                      if (index == 0) return const SizedBox(height: 24);
                      if (index == 1) {
                        final MealModel? featured =
                            (!provider.isLoading && allMeals.isNotEmpty)
                                ? allMeals.first
                                : null;
                        return BannerWidget(
                          meal: featured,
                          onOrderNow:
                              featured == null
                                  ? null
                                  : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder:
                                          (_) =>
                                              ProductDetailPage(meal: featured),
                                    ),
                                  ),
                        );
                      }
                      if (index == 2) return const SizedBox(height: 24);
                      if (index == _categoryBarIndex) {
                        return CategoryBar(
                          categories: provider.categories,
                          selectedCategory: provider.visibleCategory,
                          scrollController: _categoryScrollController,
                          onCategoryTap: _scrollToCategory,
                        );
                      }

                      final rowIndex = index - _firstMealIndex;
                      final leftIndex = rowIndex * 2;
                      final rightIndex = leftIndex + 1;

                      if (provider.isLoading) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(child: MealCardShimmer()),
                              SizedBox(width: 16),
                              Expanded(child: MealCardShimmer()),
                            ],
                          ),
                        );
                      }

                      if (leftIndex >= allMeals.length) {
                        return const SizedBox.shrink();
                      }

                      final leftMeal = allMeals[leftIndex];
                      final rightMeal =
                          rightIndex < allMeals.length
                              ? allMeals[rightIndex]
                              : null;

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(child: MealCard(meal: leftMeal)),
                            const SizedBox(width: 16),
                            Expanded(
                              child:
                                  rightMeal != null
                                      ? MealCard(meal: rightMeal)
                                      : const SizedBox(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                if (_isBarSticky && !provider.isLoading)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: CategoryBar(
                      categories: provider.categories,
                      selectedCategory: provider.visibleCategory,
                      scrollController: _stickyCategoryScrollController,
                      onCategoryTap: _scrollToCategory,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
