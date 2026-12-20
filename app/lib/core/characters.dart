import 'package:flutter/material.dart';
import 'theme.dart';

enum Pose {
  idle,
  happy,
  sad,
  talk,
  wave,
  notes,
  pencil,
  cheer,
  ready,
  crossed,
  perfect,
  lift;

  /// Width over height of the pose's picture box. Square, except the yak
  /// with its barbell, which is wider than it is tall.
  double get aspect => this == Pose.lift ? 820 / 640 : 1;
}

class CharacterInfo {
  const CharacterInfo({
    required this.key,
    required this.name,
    required this.color,
  });

  final String key;
  final String name;
  final Color color;

  String asset(Pose pose) => 'assets/characters/$key/${pose.name}.png';
}

/// The cast. Names and colours are placeholders until the final anime art and
/// names arrive — change them here and drop PNGs into `assets/characters/{key}/`.
const characters = <String, CharacterInfo>{
  'mascot': CharacterInfo(key: 'mascot', name: 'Tib', color: AppColors.brand),
  // Unit hosts. Art: host1 teacher, host2 grandmother, host3 girl,
  // host4 young man, host5 grandfather, host6 boy (spare for the next unit).
  'host1': CharacterInfo(key: 'host1', name: 'Pema', color: Color(0xFFFF9600)),
  'host2': CharacterInfo(key: 'host2', name: 'Dolma', color: Color(0xFFCE82FF)),
  'host3': CharacterInfo(key: 'host3', name: 'Lhamo', color: Color(0xFF1CB0F6)),
  'host4': CharacterInfo(key: 'host4', name: 'Norbu', color: Color(0xFFFF4B4B)),
  'host5': CharacterInfo(key: 'host5', name: 'Karma', color: Color(0xFF00CD9C)),
  'host6': CharacterInfo(
    key: 'host6',
    name: 'Tenzin',
    color: Color(0xFF2B70C9),
  ),
};

CharacterInfo characterFor(String key) =>
    characters[key] ?? characters['mascot']!;

CharacterInfo get mascot => characters['mascot']!;
