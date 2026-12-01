import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:xurmo/core/constants/app_colors.dart';
import 'package:xurmo/core/localization/app_strings.dart';
import 'package:xurmo/core/theme/app_theme.dart';
import 'package:xurmo/core/utils/haptics.dart';
import 'package:xurmo/core/utils/money.dart';
import 'package:xurmo/core/widgets/quantity_stepper.dart';
import 'package:xurmo/data/models/meal_model.dart';
import 'package:xurmo/presentation/basket/cart.dart';
import 'package:xurmo/presentation/favorites/provider/favorites_provider.dart';

class ProductDetailPage extends StatefulWidget {
  final MealModel meal;
  const ProductDetailPage({super.key, required this.meal});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  static const double _heroHeight = 340;

  /// How far the rounded content sheet overlaps the bottom of the photo.
  static const double _sheetOverlap = 28;

  final ScrollController _scrollController = ScrollController();

  /// True once the photo has scrolled away and the bar is a plain toolbar.
  /// Drives the status bar icon colour and whether the title shows in the bar.
  bool _collapsed = false;

  MealModel get _product => widget.meal;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final topInset = MediaQuery.paddingOf(context).top;
    final threshold = _heroHeight - kToolbarHeight - topInset - _sheetOverlap;
    final collapsed = _scrollController.offset > threshold;
    if (collapsed != _collapsed) setState(() => _collapsed = collapsed);
  }

  void _addToCart() {
    // Feedback is the haptic plus the basket badge incrementing, so there is
    // no toast to dismiss when adding several items in a row.
    Haptics.success();
    Cart.instance.add(_product);
  }

  /// The favorites provider sits above the app in production but not when the
  /// page is pumped on its own in tests, so the heart is simply left out then.
  FavoritesProvider? _watchFavorites(BuildContext context) {
    try {
      return context.watch<FavoritesProvider>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  Future<void> _toggleFavorite(FavoritesProvider provider) async {
    // Favorites are stored per user, so a signed-out tap is a no-op.
    if (FirebaseAuth.instance.currentUser == null) return;
    Haptics.tap();
    try {
      if (provider.isFavorite(_product.id)) {
        await provider.removeFavorite(_product.id);
      } else {
        await provider.addFavorite(_product);
      }
    } catch (e) {
      debugPrint('Failed to update favorites: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final favorites = _watchFavorites(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          _buildHeroBar(favorites),
          SliverToBoxAdapter(child: _buildContent(context)),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  // ------------------------------------------------------------------ hero

  Widget _buildHeroBar(FavoritesProvider? favorites) {
    final isFavorite = favorites?.isFavorite(_product.id) ?? false;

    return SliverAppBar(
      expandedHeight: _heroHeight,
      pinned: true,
      stretch: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      automaticallyImplyLeading: false,
      centerTitle: true,
      // Only once collapsed: while the photo shows, the name is already in
      // the content below, and a hidden duplicate would confuse screen readers.
      title: _collapsed
          ? Text(
              _product.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            )
          : null,
      // Light icons over the photo; theme-appropriate ones once collapsed.
      systemOverlayStyle: !_collapsed || AppColors.isDarkMode
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      leading: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: _CircleIconButton(
          icon: CupertinoIcons.back,
          solid: _collapsed,
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onTap: () {
            Haptics.tap();
            Navigator.of(context).maybePop();
          },
        ),
      ),
      leadingWidth: 60,
      actions: [
        if (favorites != null)
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _CircleIconButton(
              icon: isFavorite
                  ? CupertinoIcons.heart_fill
                  : CupertinoIcons.heart,
              iconColor: isFavorite ? Colors.redAccent : null,
              solid: _collapsed,
              onTap: () => _toggleFavorite(favorites),
            ),
          ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        stretchModes: const [StretchMode.zoomBackground],
        background: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              _product.imageUrl,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Container(color: AppColors.surfaceAlt);
              },
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: AppColors.surfaceAlt,
                  child: Icon(
                    CupertinoIcons.photo,
                    color: AppColors.iconSecondary,
                    size: 48,
                  ),
                );
              },
            ),
            // Top scrim keeps the status bar and the round buttons legible on
            // bright photos.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [Color(0x66000000), Color(0x00000000)],
                ),
              ),
            ),
          ],
        ),
      ),
      // The rounded top of the content sheet, drawn as the bar's bottom so it
      // overlaps the photo instead of sitting below it.
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(_sheetOverlap),
        child: Container(
          height: _sheetOverlap,
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(_sheetOverlap),
            ),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.border,
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            ),
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------- content

  Widget _buildContent(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceLg,
        AppTheme.spaceSm,
        AppTheme.spaceLg,
        AppTheme.spaceXl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _product.name,
            style: TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppTheme.spaceSm + 4),
          Wrap(
            spacing: AppTheme.spaceSm,
            runSpacing: AppTheme.spaceSm,
            children: [
              if (_product.category.isNotEmpty)
                _InfoPill(
                  icon: CupertinoIcons.square_grid_2x2,
                  label: _product.category,
                  semanticsLabel:
                      '${context.tr('category')}: ${_product.category}',
                ),
              if (_product.area.isNotEmpty)
                _InfoPill(
                  icon: CupertinoIcons.location_solid,
                  label: _product.area,
                  semanticsLabel: '${context.tr('region')}: ${_product.area}',
                ),
              if (_product.rating > 0)
                _InfoPill(
                  icon: CupertinoIcons.star_fill,
                  iconColor: AppColors.warning,
                  label: _product.rating.toStringAsFixed(1),
                ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceMd + 4),
          _PriceTag(price: _product.price),
          const SizedBox(height: AppTheme.spaceLg + 4),
          _SectionTitle(context.tr('description')),
          const SizedBox(height: AppTheme.spaceSm + 2),
          Text(
            // The stored description is TheMealDB's step-by-step recipe, which
            // reads badly as a menu blurb, so the page shows a short summary.
            'A delicious ${_product.category} dish from the ${_product.area} region, prepared with a fine selection of fresh ingredients to bring you an authentic culinary experience.',
            style: TextStyle(
              fontSize: 15,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spaceLg + 4),
          _SectionTitle(
            context.tr('ingredients_title'),
            trailing: _product.ingredients.isEmpty
                ? null
                : '${_product.ingredients.length}',
          ),
          const SizedBox(height: AppTheme.spaceMd - 4),
          if (_product.ingredients.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTheme.spaceMd),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              ),
              child: Text(
                context.tr('no_ingredients'),
                style: TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            Wrap(
              spacing: AppTheme.spaceSm,
              runSpacing: AppTheme.spaceSm,
              children: _product.ingredients
                  .map(
                    (ingredient) => Chip(
                      avatar: const Icon(
                        CupertinoIcons.checkmark_alt,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      label: Text(ingredient),
                      backgroundColor: AppColors.primarySoft,
                      side: BorderSide.none,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusPill),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      visualDensity: VisualDensity.compact,
                      labelStyle: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ bottom bar

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLarge),
        ),
        boxShadow: AppTheme.floatingShadow,
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppTheme.spaceLg - 4,
            AppTheme.spaceMd,
            AppTheme.spaceLg - 4,
            AppTheme.spaceMd,
          ),
          child: ValueListenableBuilder<int>(
            valueListenable: Cart.instance.notifier,
            builder: (context, _, __) {
              final quantity = Cart.instance.getQuantity(_product.id);
              return Row(
                children: [
                  // Once the dish is in the basket the stepper appears beside
                  // the button, so the count can be adjusted without leaving.
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: quantity > 0
                        ? Padding(
                            padding: const EdgeInsets.only(
                              right: AppTheme.spaceMd - 4,
                            ),
                            child: QuantityStepper(
                              quantity: quantity,
                              onDecrease: () =>
                                  Cart.instance.decreaseQuantity(_product),
                              onIncrease: () =>
                                  Cart.instance.increaseQuantity(_product),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.primaryGradient,
                        ),
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusMedium),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.35),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: _addToCart,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: AppColors.onPrimary,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMedium),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(CupertinoIcons.bag_badge_plus, size: 20),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                context.tr('add_to_basket'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.onPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- widgets

/// Round button floating over the photo. Translucent over the image, solid
/// once the bar has collapsed onto the page background.
class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    required this.solid,
    this.iconColor,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool solid;
  final Color? iconColor;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: solid
          ? AppColors.surfaceAlt
          : AppColors.surface.withValues(alpha: 0.9),
      shape: const CircleBorder(),
      elevation: 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 20,
            color: iconColor ?? AppColors.iconPrimary,
          ),
        ),
      ),
    );

    return Center(
      child: tooltip == null ? button : Tooltip(message: tooltip!, child: button),
    );
  }
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({
    required this.icon,
    required this.label,
    this.iconColor,
    this.semanticsLabel,
  });

  final IconData icon;
  final String label;
  final Color? iconColor;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticsLabel,
      excludeSemantics: semanticsLabel != null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppTheme.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: iconColor ?? AppColors.primary),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceTag extends StatelessWidget {
  const _PriceTag({required this.price});

  final double price;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Text(
        formatSum(price),
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.2,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, {this.trailing});

  final String text;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          text,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            ),
            child: Text(
              trailing!,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
