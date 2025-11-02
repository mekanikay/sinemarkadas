class MovieModel {
  final String id;
  final String title;
  final String genre;
  final String duration;
  final double rating;
  final String posterUrl;
  final String description;
  final int year;
  final List<String> actors;
  final String director;

  MovieModel({
    required this.id,
    required this.title,
    required this.genre,
    required this.duration,
    required this.rating,
    required this.posterUrl,
    required this.description,
    required this.year,
    required this.actors,
    required this.director,
  });

  // Factory method to create a MovieModel from JSON
  factory MovieModel.fromJson(Map<String, dynamic> json) {
    return MovieModel(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      genre: json['genre'] ?? '',
      duration: json['duration'] ?? '',
      rating: (json['rating'] ?? 0.0).toDouble(),
      posterUrl: json['posterUrl'] ?? '',
      description: json['description'] ?? '',
      year: json['year'] ?? 0,
      actors: List<String>.from(json['actors'] ?? []),
      director: json['director'] ?? '',
    );
  }

  // Convert MovieModel to JSON
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'genre': genre,
        'duration': duration,
        'rating': rating,
        'posterUrl': posterUrl,
        'description': description,
        'year': year,
        'actors': actors,
        'director': director,
      };

  // Dummy data for testing
  static List<MovieModel> dummyData() {
    return [
      MovieModel(
        id: '1',
        title: 'Inception',
        genre: 'Sci-Fi',
        duration: '2h 28m',
        rating: 4.5,
        posterUrl: 'https://via.placeholder.com/150x200',
        description: 'A thief who steals corporate secrets through the use of dream-sharing technology is given the inverse task of planting an idea into the mind of a C.E.O.',
        year: 2010,
        actors: ['Leonardo DiCaprio', 'Joseph Gordon-Levitt', 'Ellen Page'],
        director: 'Christopher Nolan',
      ),
      MovieModel(
        id: '2',
        title: 'The Shawshank Redemption',
        genre: 'Drama',
        duration: '2h 22m',
        rating: 4.8,
        posterUrl: 'https://via.placeholder.com/150x200',
        description: 'Two imprisoned men bond over a number of years, finding solace and eventual redemption through acts of common decency.',
        year: 1994,
        actors: ['Tim Robbins', 'Morgan Freeman', 'Bob Gunton'],
        director: 'Frank Darabont',
      ),
      MovieModel(
        id: '3',
        title: 'The Dark Knight',
        genre: 'Action',
        duration: '2h 32m',
        rating: 4.9,
        posterUrl: 'https://via.placeholder.com/150x200',
        description: 'When the menace known as the Joker wreaks havoc and chaos on the people of Gotham, Batman must accept one of the greatest psychological and physical tests of his ability to fight injustice.',
        year: 2008,
        actors: ['Christian Bale', 'Heath Ledger', 'Aaron Eckhart'],
        director: 'Christopher Nolan',
      ),
      MovieModel(
        id: '4',
        title: 'Pulp Fiction',
        genre: 'Crime',
        duration: '2h 34m',
        rating: 4.7,
        posterUrl: 'https://via.placeholder.com/150x200',
        description: 'The lives of two mob hitmen, a boxer, a gangster and his wife, and a pair of diner bandits intertwine in four tales of violence and redemption.',
        year: 1994,
        actors: ['John Travolta', 'Uma Thurman', 'Samuel L. Jackson'],
        director: 'Quentin Tarantino',
      ),
      MovieModel(
        id: '5',
        title: 'The Godfather',
        genre: 'Crime',
        duration: '2h 55m',
        rating: 4.9,
        posterUrl: 'https://via.placeholder.com/150x200',
        description: 'The aging patriarch of an organized crime dynasty transfers control of his clandestine empire to his reluctant son.',
        year: 1972,
        actors: ['Marlon Brando', 'Al Pacino', 'James Caan'],
        director: 'Francis Ford Coppola',
      ),
    ];
  }
}
