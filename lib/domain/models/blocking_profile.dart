import 'app_categorizer.dart';

/// Blocking profile for quick app blocking configurations
class BlockingProfile {
  final String name;
  final String description;
  final List<AppCategory> blockedCategories;
  final String icon;

  const BlockingProfile({
    required this.name,
    required this.description,
    required this.blockedCategories,
    required this.icon,
  });

  /// Predefined blocking profiles
  static const List<BlockingProfile> presets = [
    BlockingProfile(
      name: 'Deep Focus',
      description: 'Block all distracting apps for maximum concentration',
      blockedCategories: [
        AppCategory.social,
        AppCategory.games,
        AppCategory.entertainment,
        AppCategory.communication,
      ],
      icon: '🎯',
    ),
    BlockingProfile(
      name: 'Light Focus',
      description: 'Block only games and entertainment',
      blockedCategories: [
        AppCategory.games,
        AppCategory.entertainment,
      ],
      icon: '🌟',
    ),
    BlockingProfile(
      name: 'Social Media Block',
      description: 'Block only social media apps',
      blockedCategories: [
        AppCategory.social,
      ],
      icon: '📱',
    ),
    BlockingProfile(
      name: 'Gaming Block',
      description: 'Block only gaming apps',
      blockedCategories: [
        AppCategory.games,
      ],
      icon: '🎮',
    ),
    BlockingProfile(
      name: 'Custom',
      description: 'Create your own custom blocking list',
      blockedCategories: [],
      icon: '⚙️',
    ),
  ];

  /// Get profile by name
  static BlockingProfile? getByName(String name) {
    try {
      return presets.firstWhere((profile) => profile.name == name);
    } catch (e) {
      return null;
    }
  }

  /// Check if a category should be blocked in this profile
  bool shouldBlockCategory(AppCategory category) {
    return blockedCategories.contains(category);
  }

  @override
  String toString() {
    return 'BlockingProfile(name: $name, blockedCategories: ${blockedCategories.length})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BlockingProfile &&
        other.name == name &&
        other.description == description;
  }

  @override
  int get hashCode {
    return name.hashCode ^ description.hashCode;
  }
}
