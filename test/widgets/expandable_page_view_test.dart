// This file is part of kalender.
//
// SPDX-FileCopyrightText: 2023 Klarälvdalens Datakonsult AB, a KDAB Group company <info@kdab.com>
//
// SPDX-License-Identifier: MIT

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kalender/src/widgets/internal_components/expandable_page_view.dart';
import 'package:linked_pageview/linked_pageview.dart';

void main() {
  double height(WidgetTester tester) => tester.getSize(find.byType(ExpandablePageView)).height;

  Future<double> pumpPageView(
    WidgetTester tester, {
    double viewportFraction = 1,
    bool intrinsic = false,
    int initialPage = 3,
    double Function(int index)? heightOf,
    LinkedPageController? controller,
  }) async {
    final Widget pageView = ExpandablePageView(
      controller:
          controller ??
          LinkedPageControllerGroup().create(viewportFraction: viewportFraction, initialPage: initialPage),
      itemCount: 10,
      itemBuilder: (context, index) => SizedBox(height: heightOf?.call(index) ?? 30.0 + 10 * index),
    );
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: intrinsic ? IntrinsicHeight(child: pageView) : pageView,
        ),
      ),
    );
    return height(tester);
  }

  testWidgets('two visible pages take the taller height from the first frame', (tester) async {
    expect(await pumpPageView(tester, viewportFraction: 0.5), 70);
  });

  testWidgets('an intrinsic height query takes the current height', (tester) async {
    await pumpPageView(tester, intrinsic: true);
    await tester.pumpAndSettle();

    expect(height(tester), 60);
  });

  for (final frame in [16, 50]) {
    testWidgets('a jump to an unmeasured page after a drag back keeps the height, $frame ms frames', (tester) async {
      final controller = LinkedPageControllerGroup().create(initialPage: 0);
      await pumpPageView(tester, controller: controller, heightOf: (index) => index == 1 ? 40 : 100);
      await tester.drag(find.byType(ExpandablePageView), const Offset(-100, 0));
      await tester.pumpAndSettle();

      controller.jumpToPage(7);
      final heights = <double>[];
      for (var i = 0; i < 8; i++) {
        await tester.pump(Duration(milliseconds: frame));
        heights.add(height(tester));
      }

      expect(heights, List.filled(8, 100.0));
    });
  }
}
