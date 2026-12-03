import 'package:flutter_test/flutter_test.dart';
import 'package:vanipedia_app/core/wiki_links.dart';
import 'package:vanipedia_app/models/models.dart';

void main() {
  group('WikiPageRef', () {
    test('encodes and decodes site-prefixed refs and legacy plain titles', () {
      const ref = WikiPageRef(WikiSite.vanisource, 'Bhagavad-gita As It Is');
      final encoded = ref.encode();
      expect(WikiPageRef.decode(encoded), ref);

      final legacy = WikiPageRef.decode('Main Page');
      expect(legacy.site, WikiSite.vanipedia);
      expect(legacy.title, 'Main Page');
    });
  });

  group('WikiLinks.pageRefFromUri', () {
    test('resolves all four Vanipedia ecosystem hosts and www variants', () {
      expect(
        WikiLinks.pageRefFromUri(
          Uri.parse('https://vanipedia.org/wiki/%C5%9Ar%C4%ABla_Prabhup%C4%81da%27s_Books'),
        ),
        const WikiPageRef(WikiSite.vanipedia, "Śrīla Prabhupāda's Books"),
      );
      expect(
        WikiLinks.pageRefFromUri(
          Uri.parse('https://www.vanisource.org/wiki/Bg._2.13'),
        ),
        const WikiPageRef(WikiSite.vanisource, 'Bg. 2.13'),
      );
      expect(
        WikiLinks.pageRefFromUri(
          Uri.parse('https://vaniquotes.org/wiki/Category:Krsna_Is_God'),
        ),
        const WikiPageRef(WikiSite.vaniquotes, 'Category:Krsna Is God'),
      );
      expect(
        WikiLinks.pageRefFromUri(
          Uri.parse('https://vanimedia.org/wiki/Audio'),
        ),
        const WikiPageRef(WikiSite.vanimedia, 'Audio'),
      );
    });

    test('resolves relative wiki links against defaultSite', () {
      expect(
        WikiLinks.pageRefFromUri(
          Uri.parse('/wiki/Main_Page'),
          defaultSite: WikiSite.vanisource,
        ),
        const WikiPageRef(WikiSite.vanisource, 'Main Page'),
      );
    });

    test('ignores special pages, edit links, and external hosts', () {
      expect(
        WikiLinks.pageRefFromUri(
          Uri.parse('https://vanipedia.org/wiki/Special:Search'),
        ),
        isNull,
      );
      expect(
        WikiLinks.pageRefFromUri(
          Uri.parse('https://vanipedia.org/w/index.php?title=Foo&action=edit'),
        ),
        isNull,
      );
      expect(
        WikiLinks.pageRefFromUri(Uri.parse('https://example.com/wiki/Foo')),
        isNull,
      );
    });
  });

  group('WikiLinks audio detection', () {
    test('distinguishes direct audio streams from File: wiki pages', () {
      expect(
        WikiLinks.isDirectAudio(Uri.parse('https://cdn.example.org/lecture.MP3')),
        isTrue,
      );
      expect(
        WikiLinks.isDirectAudio(
          Uri.parse('https://vanimedia.org/wiki/File:Lecture.mp3'),
        ),
        isFalse,
      );
    });

    test('extracts File: audio titles and ignores non-audio File: pages', () {
      expect(
        WikiLinks.audioFileTitleFromUri(
          Uri.parse('https://vanimedia.org/wiki/File:660307BG-NY_1.mp3'),
        ),
        'File:660307BG-NY_1.mp3',
      );
      expect(
        WikiLinks.audioFileTitleFromUri(
          Uri.parse('https://vanimedia.org/wiki/File:Prabhupada.jpg'),
        ),
        isNull,
      );
    });
  });
}
