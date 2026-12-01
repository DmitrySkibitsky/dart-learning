import 'package:material_ui/material_ui.dart';

/// Exercise 3, part A. Pushes a page that lists [items] and completes with the one the user
/// taps.
///
/// The page is a `Scaffold` with an `AppBar` titled [title] and one `ListTile` per item whose
/// title is `Text(label(item))`. Tapping a tile pops the page with that item. Leaving the page
/// with the back button completes the future with null.
Future<T?> pickFromList<T>(
  BuildContext context, {
  required String title,
  required List<T> items,
  required String Function(T item) label,
}) {
  return Navigator.push<T>(
    context,
    MaterialPageRoute(
      builder: (context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          children: [
            for (final item in items)
              ListTile(title: Text(label(item)), onTap: () => Navigator.pop(context, item)),
          ],
        ),
      ),
    ),
  );
}

/// Exercise 3, part B. A field that shows the chosen city and lets the user pick another.
///
/// Shows `Text('City: <name>')`, or `Text('City: none')` before anything is picked, and a
/// `TextButton` "Choose" that opens [pickFromList] over [cities] with the title "Cities". Picking
/// a city shows it and calls [onChanged]; going back keeps the previous choice and does not call
/// [onChanged].
class CityField extends StatefulWidget {
  const CityField({super.key, required this.cities, this.onChanged});

  final List<String> cities;
  final ValueChanged<String>? onChanged;

  @override
  State<CityField> createState() => _CityFieldState();
}

class _CityFieldState extends State<CityField> {
  String? _city;

  Future<void> _choose() async {
    final city = await pickFromList(
      context,
      title: 'Cities',
      items: widget.cities,
      label: (c) => c,
    );
    // The page could have been closed while the picker was open.
    if (!mounted || city == null) return;
    setState(() => _city = city);
    widget.onChanged?.call(city);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('City: ${_city ?? 'none'}'),
        TextButton(onPressed: _choose, child: const Text('Choose')),
      ],
    );
  }
}
