import 'package:flutter_test/flutter_test.dart';
import 'package:lab16/models/post.dart';

void main() {
  group('Post model', () {
    test('should parse JSON into a Post', () {
      final json = {
        'id': 1,
        'title': 'Hola Mundo',
        'body': 'Contenido de prueba',
        'userId': 7,
      };

      final post = Post.fromJson(json);

      expect(post.id, 1);
      expect(post.title, 'Hola Mundo');
      expect(post.body, 'Contenido de prueba');
      expect(post.userId, 7);
    });
  });
}
