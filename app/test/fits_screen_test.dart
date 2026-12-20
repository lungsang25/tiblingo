import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tiblingo/data/models.dart';
import 'package:tiblingo/features/lesson/exercise_views.dart';

import 'fakes.dart';

/// One page of each type, with the longest content Unit 1 has.
const _pages = <String, Map<String, dynamic>>{
  'select_image': {
    'prompt': 'Select the correct image',
    'payload': {
      'tibetan': 'དཔེ་དེབ་',
      'wylie': 'dpe deb',
      'english': 'book',
      'new_word': true,
      'word': 'dpe_deb',
      'audio': 'dpe_deb',
      'options': [
        {'word': 'ku_shu', 'label': 'Apple', 'image': 'apple'},
        {'word': 'dpe_deb', 'label': 'Book', 'image': 'book'},
        {'word': 'bu_mo', 'label': 'Girl', 'image': 'girl'},
        {'word': 'bu', 'label': 'Boy', 'image': 'boy'},
      ],
      'answer': 'Book',
    },
  },
  'select_translation': {
    'prompt': 'Select the correct translation',
    'payload': {
      'english': 'boy',
      'options': [
        {'tibetan': 'བུ་', 'word': 'bu'},
        {'tibetan': 'དཔེ་དེབ་', 'word': 'dpe_deb'},
        {'tibetan': 'སེམས་ཅན་', 'word': 'sems_can'},
      ],
      'answer': 'བུ་',
    },
  },
  'fill_blank': {
    'prompt': 'Fill in the blank',
    'payload': {
      'before': 'སྒྲོལ་མ་བུད་མེད་',
      'after': '',
      'options': [
        {'tibetan': 'ཡིན་', 'word': 'yin'},
        {'tibetan': 'འདུག་', 'word': 'dug'},
        {'tibetan': 'རེད་', 'word': 'red'},
      ],
      'answer': 'རེད་',
      'sentence': 'སྒྲོལ་མ་བུད་མེད་རེད་',
    },
  },
  'listen_match': {
    'prompt': 'Tap the matching pairs',
    'payload': {
      'english': [
        {'text': 'woman', 'word': 'bud_med'},
        {'text': 'book', 'word': 'dpe_deb'},
        {'text': 'girl', 'word': 'bu_mo'},
        {'text': 'boy', 'word': 'bu'},
      ],
      'tibetan': [
        {'text': 'བུད་མེད་', 'word': 'bud_med'},
        {'text': 'དཔེ་དེབ་', 'word': 'dpe_deb'},
        {'text': 'བུ་', 'word': 'bu'},
        {'text': 'བུ་མོ་', 'word': 'bu_mo'},
      ],
      'answer': ['bud_med', 'dpe_deb', 'bu_mo', 'bu'],
    },
  },
  'letter_match': {
    'prompt': 'Tap the matching pairs',
    'payload': {
      'english': [
        {'text': 'ku', 'word': 'ku'},
        {'text': 'ga', 'word': 'ga'},
        {'text': 'ba', 'word': 'ba'},
        {'text': 'nga', 'word': 'nga'},
        {'text': 'da', 'word': 'da'},
      ],
      'tibetan': [
        {'text': 'ག་', 'word': 'ga', 'audio': 'letters/ga'},
        {'text': 'ང་', 'word': 'nga', 'audio': 'words/nga'},
        {'text': 'ད་', 'word': 'da', 'audio': 'letters/da'},
        {'text': 'ཀུ་', 'word': 'ku', 'audio': 'letters/ku'},
        {'text': 'བ་', 'word': 'ba', 'audio': 'letters/ba'},
      ],
      'answer': ['ku', 'ga', 'ba', 'nga', 'da'],
    },
  },
  'listen_select': {
    'prompt': 'What do you hear?',
    'payload': {
      'audio': 'letters/re',
      'options': [
        {'label': 'ra', 'audio': 'letters/ra'},
        {'label': 're', 'audio': 'letters/re'},
        {'label': 'mo', 'audio': 'words/mo'},
        {'label': 'ku', 'audio': 'letters/ku'},
      ],
      'answer': 're',
    },
  },
  'match': {
    'prompt': 'Tap the matching pairs',
    'payload': {
      'english': [
        {'text': 'boy', 'word': 'bu'},
        {'text': 'apple', 'word': 'ku_shu'},
        {'text': 'girl', 'word': 'bu_mo'},
        {'text': 'book', 'word': 'dpe_deb'},
      ],
      'tibetan': [
        {'text': 'དཔེ་དེབ་', 'word': 'dpe_deb'},
        {'text': 'བུ་མོ་', 'word': 'bu_mo'},
        {'text': 'ཀུ་ཤུ་', 'word': 'ku_shu'},
        {'text': 'བུ་', 'word': 'bu'},
      ],
      'answer': ['bu', 'ku_shu', 'bu_mo', 'dpe_deb'],
    },
  },
  'listen_tap': {
    'prompt': 'Tap what you hear',
    'payload': {
      'audio': 'dpe_deb_gcig_dang_ku_shu_gcig',
      'english': 'a book and an apple',
      'tokens': [
        {'text': 'གཅིག་', 'word': 'gcig'},
        {'text': 'གཅིག་', 'word': 'gcig'},
        {'text': 'དང་', 'word': 'dang'},
        {'text': 'དཔེ་དེབ་', 'word': 'dpe_deb'},
        {'text': 'ཡིན་', 'word': 'yin'},
        {'text': 'ཀུ་ཤུ་', 'word': 'ku_shu'},
      ],
      'answer': ['དཔེ་དེབ་', 'གཅིག་', 'དང་', 'ཀུ་ཤུ་', 'གཅིག་'],
    },
  },
  'translate_tap': {
    'prompt': 'Translate this sentence',
    'payload': {
      'audio': 'dpe_deb_dang_ku_shu',
      'new_word': true,
      'words': [
        {
          'text': 'དཔེ་དེབ་',
          'word': 'dpe_deb',
          'hints': ['book'],
        },
        {
          'text': 'དང་',
          'word': 'dang',
          'hints': ['and'],
        },
        {
          'text': 'ཀུ་ཤུ་',
          'word': 'ku_shu',
          'hints': ['apple'],
        },
      ],
      'tokens': ['and', 'apple', 'Book', 'boy'],
      'answer': ['Book', 'and', 'apple'],
    },
  },
  'translate_to_bo': {
    'prompt': 'Translate this sentence',
    'payload': {
      'hard': true,
      'words': [
        {
          'text': 'That',
          'hints': ['དེ་'],
        },
        {
          'text': 'boy',
          'hints': ['བུ་'],
        },
        {
          'text': 'and',
          'hints': ['དང་'],
        },
        {
          'text': 'this',
          'hints': ['འདི་'],
        },
        {
          'text': 'girl',
          'hints': ['བུ་མོ་'],
        },
      ],
      'tokens': [
        {'text': 'བུ་', 'word': 'bu'},
        {'text': 'དང་', 'word': 'dang'},
        {'text': 'བུ་མོ་', 'word': 'bu_mo'},
        {'text': 'གནམ་གྲུ་', 'word': 'gnam_gru'},
        {'text': 'འདི་', 'word': 'di'},
        {'text': 'དེ་', 'word': 'de'},
      ],
      'answer': ['བུ་', 'དེ་', 'དང་', 'བུ་མོ་', 'འདི་'],
    },
  },
};

/// Screens without their safe areas: a small phone, a large phone, and a
/// laptop browser window.
const _screens = {
  'iPhone SE': Size(375, 647),
  'iPhone 14': Size(390, 763),
  'browser': Size(760, 958),
};

/// The app's real fonts: the test font's square glyphs are taller.
Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final f in files) {
      final bytes = File('assets/fonts/$f').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('Nunito', [
    for (final w in ['Regular', 'SemiBold', 'Bold', 'ExtraBold', 'Black'])
      'Nunito-$w.ttf',
  ]);
  await load('NotoSerifTibetan', [
    'NotoSerifTibetan-Regular.ttf',
    'NotoSerifTibetan-Bold.ttf',
  ]);
}

void main() {
  for (final MapEntry(key: screen, value: size) in _screens.entries) {
    for (final MapEntry(key: type, value: page) in _pages.entries) {
      testWidgets('$type fits a $screen screen without scrolling', (
        tester,
      ) async {
        await _loadFonts();
        await tester.binding.setSurfaceSize(size);
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final repo = await pumpApp(tester, token: 'saved');
        repo.lessonDetail = LessonDetail.fromJson({
          'id': 1,
          'kind': 'lesson',
          'title': 'Lesson 1',
          'xp_reward': 10,
          'unit_title': 'Form basic sentences',
          'character_key': 'host1',
          'exercises': [
            {'id': 1, 'type': type, ...page},
          ],
        });
        await settle(tester, 20);
        await tester.tap(find.byKey(const Key('node-1')));
        await settle(tester, 4);
        await tester.tap(find.byKey(const Key('popover-start')));
        await settle(tester, 10);

        final view = find.byType(ExerciseView);
        expect(view, findsOneWidget);
        final scrollables = find.descendant(
          of: view,
          matching: find.byType(Scrollable),
        );
        for (final s in tester.stateList<ScrollableState>(scrollables)) {
          expect(s.position.maxScrollExtent, 0);
        }
      });
    }
  }
}
