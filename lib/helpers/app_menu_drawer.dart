// สามขีด Hamburger 

import 'package:flutter/material.dart';

import '../constants/app_routes.dart';

class Appmenudrawer extends StatelessWidget {
  const Appmenudrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final currentRoute = ModalRoute.of(context)?.settings.name;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Election Watch',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text('เมนูหลัก'),
                ],
              ),
            ),
            _menuItem(
              context,
              currentRoute,
              route: Approutes.home,
              icon: Icons.dashboard,
              title: 'Home',
            ),
            _menuItem(
              context,
              currentRoute,
              route: Approutes.addIncident,
              icon: Icons.report,
              title: 'Report',
            ),
            _menuItem(
              context,
              currentRoute,
              route: Approutes.editStation,
              icon: Icons.edit_location_alt,
              title: 'Edit Station',
            ),
            _menuItem(
              context,
              currentRoute,
              route: Approutes.incidentList,
              icon: Icons.list_alt,
              title: 'List',
            ),
            _menuItem(
              context,
              currentRoute,
              route: Approutes.searchFilter,
              icon: Icons.search,
              title: 'Search',
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(
    BuildContext context,
    String? currentRoute, {
    required String route,
    required IconData icon,
    required String title,
  }) {
    final selected = currentRoute == route;
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      selected: selected,
      onTap: () {
        Navigator.pop(context);
        if (!selected) {
          Navigator.pushNamedAndRemoveUntil(context, route, (routeItem) => routeItem.isFirst);
        }
      },
    );
  }
}
