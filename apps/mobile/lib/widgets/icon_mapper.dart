import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

IconData mapModuleIcon(String key) {
  switch (key) {
    case 'car':
      return LucideIcons.car;
    case 'shopping_bag':
      return LucideIcons.shoppingBag;
    case 'flame':
      return LucideIcons.flame;
    case 'pill':
      return LucideIcons.pill;
    case 'compass':
      return LucideIcons.compass;
    case 'utensils':
      return LucideIcons.utensils;
    case 'key':
      return LucideIcons.key;
    case 'graduation_cap':
      return LucideIcons.graduationCap;
    case 'phone':
      return LucideIcons.phoneCall;
    case 'book_open':
      return LucideIcons.bookOpen;
    case 'search':
      return LucideIcons.search;
    case 'home':
      return LucideIcons.home;
    case 'soup':
      return LucideIcons.utensilsCrossed;
    case 'trophy':
      return LucideIcons.trophy;
    case 'dumbbell':
      return LucideIcons.dumbbell;
    case 'sparkles':
      return LucideIcons.sparkles;
    case 'music':
      return LucideIcons.music;
    case 'heart_pulse':
      return LucideIcons.heartPulse;
    case 'shield_check':
    case 'shield':
      return LucideIcons.shieldCheck;
    case 'moon':
      return LucideIcons.moon;
    case 'ticket':
      return LucideIcons.ticket;
    default:
      return LucideIcons.zap;
  }
}

Color parseHexColor(String hex, {Color fallback = const Color(0xFF2563EB)}) {
  final cleaned = hex.replaceFirst('#', '');
  if (cleaned.length != 6) return fallback;
  final parsed = int.tryParse('FF$cleaned', radix: 16);
  return parsed != null ? Color(parsed) : fallback;
}
