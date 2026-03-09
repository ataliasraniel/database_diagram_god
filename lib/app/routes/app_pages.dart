import 'package:get/get.dart';
import '../modules/home/bindings.dart';
import '../modules/home/view.dart';
import 'app_routes.dart';

class AppPages {
  static final pages = [
    GetPage(
      name: Routes.home,
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
  ];
}
