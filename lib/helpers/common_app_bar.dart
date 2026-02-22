// ไว้สร้าง AppBar ใช้ร่วม 

import 'package:flutter/material.dart';

import '../constants/app_routes.dart';

PreferredSizeWidget commonAppBar(BuildContext context, String title) {
  return AppBar(
    title: Text(title),
    actions: [
      IconButton(
        tooltip: 'Home',
        onPressed: () {
          Navigator.pushNamedAndRemoveUntil(
            context,
            Approutes.home,
            (route) => false,
          );
        },
        icon: const Icon(Icons.home),
      ),
    ],
  );
}
