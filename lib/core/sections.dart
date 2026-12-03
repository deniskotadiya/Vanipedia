import 'package:flutter/material.dart';

import '../models/models.dart';

class DiscoveryTopic {
  const DiscoveryTopic({
    required this.label,
    required this.subtitle,
    required this.target,
    required this.icon,
    this.fallbackSearch,
  });

  final String label;
  final String subtitle;
  final WikiPageRef target;
  final IconData icon;
  final String? fallbackSearch;
}

class SectionLink {
  const SectionLink(
    this.label,
    this.pageTitle,
    this.icon, {
    this.site = WikiSite.vanipedia,
    this.fallbackSearch,
  });

  final String label;
  final String pageTitle;
  final IconData icon;
  final WikiSite site;
  final String? fallbackSearch;

  WikiPageRef get ref => WikiPageRef(site, pageTitle);
}

class SectionGroup {
  const SectionGroup(this.name, this.items);
  final String name;
  final List<SectionLink> items;
}

class ExternalLink {
  const ExternalLink(this.label, this.url, this.icon);
  final String label;
  final String url;
  final IconData icon;
}

/// Curated entry points for seekers learning about God, Krishna, and Vedic wisdom.
const kGodTopics = <DiscoveryTopic>[
  DiscoveryTopic(
    label: 'Who Is God / Kṛṣṇa?',
    subtitle: 'Quotes & teachings on Kṛṣṇa as the Supreme',
    target: WikiPageRef(WikiSite.vaniquotes, 'Category:Krsna Is God'),
    icon: Icons.auto_awesome,
    fallbackSearch: 'Krishna is God',
  ),
  DiscoveryTopic(
    label: 'Bhagavad-gītā',
    subtitle: 'Essential wisdom spoken by Lord Kṛṣṇa',
    target: WikiPageRef(WikiSite.vanipedia, "Śrīla Prabhupāda's Books"),
    icon: Icons.menu_book_rounded,
    fallbackSearch: 'Bhagavad-gita',
  ),
  DiscoveryTopic(
    label: 'Prayers & Chanting',
    subtitle: 'Vedic prayers, hymns & Hare Kṛṣṇa mantra',
    target: WikiPageRef(WikiSite.vaniquotes, 'Category:Prayers'),
    icon: Icons.self_improvement,
    fallbackSearch: 'Prayers',
  ),
  DiscoveryTopic(
    label: 'Themes of Vedic Wisdom',
    subtitle: 'Soul, karma, devotion & purpose of life',
    target: WikiPageRef(WikiSite.vanipedia, 'Compilation: Themes'),
    icon: Icons.explore_outlined,
    fallbackSearch: 'Themes',
  ),
];

/// Quick-browse collections for the Listen hub.
const kListenTopics = <SectionLink>[
  SectionLink(
    'Audio Recordings',
    "Śrīla Prabhupāda's Audio Recordings",
    Icons.headphones,
  ),
  SectionLink(
    'Vanimedia Audio',
    'Audio',
    Icons.library_music_outlined,
    site: WikiSite.vanimedia,
    fallbackSearch: 'Audio',
  ),
  SectionLink(
    'Lectures',
    "Śrīla Prabhupāda's Lectures",
    Icons.record_voice_over,
  ),
  SectionLink(
    'Morning Walks',
    "Śrīla Prabhupāda's Morning Walks",
    Icons.directions_walk,
  ),
  SectionLink(
    'Conversations',
    "Śrīla Prabhupāda's Conversations",
    Icons.forum_outlined,
  ),
  SectionLink(
    'Video Recordings',
    "Śrīla Prabhupāda's Video Recordings",
    Icons.ondemand_video,
  ),
];

/// Mirrors the site's main menu.
const kSectionGroups = <SectionGroup>[
  SectionGroup('His Teachings', [
    SectionLink('Books', "Śrīla Prabhupāda's Books", Icons.menu_book),
    SectionLink('Lectures', "Śrīla Prabhupāda's Lectures", Icons.record_voice_over),
    SectionLink('Conversations', "Śrīla Prabhupāda's Conversations", Icons.forum),
    SectionLink('Morning Walks', "Śrīla Prabhupāda's Morning Walks", Icons.directions_walk),
    SectionLink('Letters', "Śrīla Prabhupāda's Letters", Icons.mail_outline),
    SectionLink('Back to Godhead', "Śrīla Prabhupāda's Back to Godhead Magazines", Icons.auto_stories),
    SectionLink('Other Writings', "Śrīla Prabhupāda's Other Writings", Icons.edit_note),
    SectionLink('Audio Recordings', "Śrīla Prabhupāda's Audio Recordings", Icons.headphones),
    SectionLink('Video Recordings', "Śrīla Prabhupāda's Video Recordings", Icons.ondemand_video),
  ]),
  SectionGroup('Srila Prabhupada', [
    SectionLink('Who Is Prabhupāda', 'Who Is Śrīla Prabhupāda', Icons.person_outline),
    SectionLink('Timeline of His Life', "Timeline of Śrīla Prabhupāda's Life", Icons.timeline),
    SectionLink('His Images', "Śrīla Prabhupāda's Image Galleries", Icons.photo_library_outlined),
    SectionLink('Training Disciples', 'Śrīla Prabhupāda Training Disciples', Icons.school_outlined),
    SectionLink('Remembering Him', 'Remembering Śrīla Prabhupāda', Icons.favorite_border),
    SectionLink('Wit & Wisdom', "Śrīla Prabhupāda's Wit & Wisdom", Icons.lightbulb_outline),
    SectionLink('In Media', 'Category:Srila Prabhupada in the Media', Icons.newspaper),
    SectionLink('Disciple Lists', "Śrīla Prabhupāda's Disciple Lists", Icons.groups_outlined),
  ]),
  SectionGroup('Thematic Compilations', [
    SectionLink('Personalities', 'Compilation: Personalities', Icons.people_outline),
    SectionLink('Articles', 'Compilation: Articles', Icons.article_outlined),
    SectionLink('Themes', 'Compilation: Themes', Icons.topic_outlined),
    SectionLink('Dictionaries', 'Compilation: Dictionaries', Icons.translate),
    SectionLink('Lists', 'Compilation: Lists', Icons.list_alt),
    SectionLink('Names', 'Compilation: Names', Icons.badge_outlined),
    SectionLink('Places', 'Compilation: Places', Icons.place_outlined),
    SectionLink('Opposites', 'Compilation: Opposites', Icons.swap_horiz),
    SectionLink('Questions to Prabhupāda', 'Compilation: Questions to Prabhupada', Icons.help_outline),
    SectionLink('Types', 'Compilation: Types', Icons.account_tree_outlined),
    SectionLink('Umbrella Categories', 'Compilation: Umbrella Categories', Icons.umbrella_outlined),
  ]),
  SectionGroup('Languages & About', [
    SectionLink('Languages by Region', 'Languages: By Region', Icons.language),
    SectionLink('Featured Language Projects', 'Languages: Featured Projects', Icons.star_outline),
    SectionLink('Vanipedia Vision', 'Vanipedia Vision', Icons.visibility_outlined),
    SectionLink('Community', 'Vanipedia Community', Icons.groups),
    SectionLink('Inspiration', 'Vanipedia Inspiration', Icons.wb_sunny_outlined),
    SectionLink('Vaniseva', 'Vaniseva', Icons.volunteer_activism_outlined),
  ]),
];

/// Sister wikis that open natively inside the app.
const kSisterPortals = <SectionLink>[
  SectionLink(
    'Vaniquotes',
    'Main Page',
    Icons.format_quote,
    site: WikiSite.vaniquotes,
  ),
  SectionLink(
    'Vanisource',
    'Main Page',
    Icons.source_outlined,
    site: WikiSite.vanisource,
  ),
  SectionLink(
    'Vanimedia',
    'Main Page',
    Icons.video_library_outlined,
    site: WikiSite.vanimedia,
  ),
];

const kExternalLinks = <ExternalLink>[
  ExternalLink(
    'YouTube – Vanimedia Prabhupada',
    'https://www.youtube.com/@VanimediaPrabhupada',
    Icons.play_circle_outline,
  ),
  ExternalLink(
    'Telegram – FlowerGarland',
    'https://t.me/VanipediaFlowerGarland',
    Icons.send_outlined,
  ),
];
