class Story {
  const Story(
    this.id,
    this.title,
    this.genre,
    this.episodes,
    this.image, {
    this.description,
    this.originId,
    this.source,
    this.scene,
  });

  final String id;
  final String title;
  final String genre;
  final int episodes;
  final String image;
  final String? description;
  final String? originId;
  final String? source;
  final String? scene;
}

const stories = [
  Story(
    'demo:0',
    'A Second First Kiss',
    'Romance',
    36,
    'assets/images/second_first_kiss.jpg',
  ),
  Story(
    'demo:1',
    'The Other Side of Us',
    'Drama',
    42,
    'assets/images/other_side_of_us.jpg',
  ),
  Story(
    'demo:2',
    'After the Rain',
    'Romance',
    48,
    'assets/images/after_the_rain.jpg',
  ),
  Story(
    'demo:3',
    'A Little Unexpected',
    'Comedy',
    32,
    'assets/images/a_little_unexpected.jpg',
  ),
  Story(
    'demo:4',
    'The Last Secret',
    'Mystery',
    40,
    'assets/images/last_secret.jpg',
  ),
];

const genres = ['All', 'Romance', 'Drama', 'Comedy', 'Mystery'];
