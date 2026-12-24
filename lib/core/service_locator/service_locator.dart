import 'package:english_connect/main.dart';
import 'package:english_connect/ui/ui.dart';

class ServiceLocator {
  static final instance = ServiceLocator._internal();

  ServiceLocator._internal();

  void registerDependencies() {
    _registerViewModel();
  }

  void _registerViewModel() {
    locator.registerFactory<GameViewModel>(() => GameViewModel());
    locator.registerFactory<TopicViewModel>(() => TopicViewModel());
  }
}
