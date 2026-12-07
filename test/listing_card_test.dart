import 'package:flutter_test/flutter_test.dart';
// Kept for Flutter 3.24.5 support. Switch to material_ui when everyone is on 3.47+.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:urfunfarming_mobile/marketplace/market_api.dart';
import 'package:urfunfarming_mobile/theme.dart';
import 'package:urfunfarming_mobile/widgets/listing_card.dart';

Harvest listing({
  String title = 'Cherry tomatoes',
  String price = 'Rp12.000',
  String photo = '',
}) =>
    Harvest({
      'id': 'a1',
      'title': title,
      'area': 'Beji',
      'city': 'Depok',
      'price_label': price,
      'price_unit_label': 'bunch',
      'image_url': photo,
    });

Future<void> pump(WidgetTester tester, Widget child) =>
    tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Scaffold(body: Center(child: child)),
    ));

void main() {
  testWidgets('shows the title, place and price from the listing',
      (tester) async {
    await pump(tester, ListingCard(listing: listing(), onView: () {}));
    expect(find.text('Cherry tomatoes'), findsOneWidget);
    expect(find.text('Beji, Depok'), findsOneWidget);
    expect(find.text('Rp12.000 / bunch'), findsOneWidget);
    expect(tester.getSize(find.byType(ListingCard)).width, 169);
    expect(tester.getSize(find.byType(ClipRRect)).width, 147);
    expect(tester.getSize(find.byType(OutlinedButton)).height, 44);
    final label = tester.widget<RichText>(find.descendant(
        of: find.text('View listing'), matching: find.byType(RichText)));
    expect(label.text.style!.fontFamily, 'Poppins');
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a free listing just says Free', (tester) async {
    await pump(
        tester, ListingCard(listing: listing(price: 'Free'), onView: () {}));
    expect(find.text('Free'), findsOneWidget);
  });

  testWidgets('View listing calls onView and names the listing',
      (tester) async {
    final handle = tester.ensureSemantics();
    var views = 0;
    await pump(tester, ListingCard(listing: listing(), onView: () => views++));
    await tester.tap(find.text('View listing'));
    expect(views, 1);
    expect(
        find.bySemanticsLabel('View listing, Cherry tomatoes'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a photo URL is shown in the photo slot', (tester) async {
    await pump(
        tester,
        ListingCard(
            listing: listing(photo: 'https://example.test/tomato.jpg'),
            onView: () {}));
    final image = tester.widget<Image>(find.byType(Image));
    expect(
        (image.image as NetworkImage).url, 'https://example.test/tomato.jpg');
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('works on its own in a vertical list', (tester) async {
    await pump(
        tester,
        ListView(children: [
          ListingCard(listing: listing(), onView: () {}),
          const ListingCardPlaceholder(),
        ]));
    expect(tester.takeException(), isNull);
  });

  testWidgets('cards in a row share a height and line up their buttons',
      (tester) async {
    await pump(
        tester,
        IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ListingCard(listing: listing(title: 'Kale'), onView: () {}),
            ListingCard(
                listing: listing(title: 'Very long name of a rooftop harvest'),
                onView: () {}),
            const ListingCardPlaceholder(),
          ]),
        ));
    final cards = find.byWidgetPredicate(
        (w) => w is ListingCard || w is ListingCardPlaceholder);
    final heights = cards
        .evaluate()
        .map((e) => tester.getSize(find.byWidget(e.widget)).height);
    expect(heights.toSet(), hasLength(1));
    final buttons = find.byType(OutlinedButton);
    expect(tester.getBottomLeft(buttons.first).dy,
        tester.getBottomLeft(buttons.last).dy);
    expect(tester.getBottomLeft(buttons.first).dy,
        tester.getBottomLeft(find.byType(ListingCard).first).dy - 11);
  });
}
