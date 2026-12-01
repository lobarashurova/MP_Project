import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
// Firebase's bundled test helper mocks the native initialization channel.
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:xurmo/core/errors/app_exception.dart';
import 'package:xurmo/data/models/meal_model.dart';
import 'package:xurmo/data/repositories/product_repository.dart';
import 'package:xurmo/presentation/favorites/provider/favorites_provider.dart';
import 'package:xurmo/presentation/home/home_page.dart';
import 'package:xurmo/presentation/home/providers/home_provider.dart';
import 'package:xurmo/presentation/home/widgets/search_bar_widget.dart';

class MenuRepository extends ProductRepository {
  bool offline = false;

  @override
  Future<ProductsResult> fetchProducts({
    int count = 20,
    bool forceRefresh = false,
  }) async => ProductsResult(
    products: List.generate(
      31,
      (i) => MealModel(
        id: '$i',
        name: 'Meal $i',
        category: i.isEven ? 'Chicken' : 'Beef',
        price: 12000,
        imageUrl: '',
        rating: 4.5,
        description: '',
        area: '',
      ),
    ),
    failure: offline ? const AppException.noConnection() : null,
    fromCache: offline,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    directory = await Directory.systemTemp.createTemp('home_scroll_test');
    Hive.init(directory.path);
    Hive.registerAdapter(MealModelAdapter());
    await Hive.openBox('shopping_cart');
  });

  tearDownAll(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  testWidgets(
    'search stays fixed and menu scrolling survives category and offline updates',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = MenuRepository();
      final home = HomeProvider(repository: repository);
      final favorites = FavoritesProvider(
        authStateChanges: const Stream.empty(),
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: home),
            ChangeNotifierProvider.value(value: favorites),
          ],
          child: const MaterialApp(home: HomePage()),
        ),
      );
      await tester.pumpAndSettle();
      final listFinder = find.byType(ScrollablePositionedList);
      final initialSearchPosition = tester.getTopLeft(
        find.byType(SearchBarWidget),
      );
      int firstVisible() {
        final list = tester.widget<ScrollablePositionedList>(listFinder);
        return list.itemPositionsNotifier!.itemPositions.value
            .where(
              (item) => item.itemTrailingEdge > 0 && item.itemLeadingEdge < 1,
            )
            .map((item) => item.index)
            .reduce((a, b) => a < b ? a : b);
      }

      var previous = firstVisible();
      for (var i = 0; i < 30; i++) {
        await tester.drag(listFinder, const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(firstVisible(), greaterThanOrEqualTo(previous));
        previous = firstVisible();
        expect(
          tester.getTopLeft(find.byType(SearchBarWidget)),
          initialSearchPosition,
        );
      }
      expect(previous, greaterThan(4));
      expect(find.text('Meal 30'), findsOneWidget);
      final listState = tester.state(listFinder);

      repository.offline = true;
      await home.refreshProducts();
      await tester.pumpAndSettle();
      expect(tester.state(listFinder), same(listState));
      expect(firstVisible(), greaterThan(4));
      expect(tester.takeException(), isNull);

      repository.offline = false;
      await home.refreshProducts();
      await tester.pumpAndSettle();
      expect(tester.state(listFinder), same(listState));
      expect(firstVisible(), greaterThan(4));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      home.dispose();
      favorites.dispose();
    },
  );
}
