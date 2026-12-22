import 'package:english_connect/core/core.dart';
import 'package:english_connect/ui/ui.dart';

final class ProfileViewModel extends BaseViewModel {
  PlayerStatsService get stats => PlayerStatsService.instance;

  Future<void> updateProfile({String? name, int? avatarIndex}) {
    return stats.updateProfile(name: name, avatarIndex: avatarIndex);
  }

  Future<void> resetProgress() {
    return stats.resetStats();
  }
}
