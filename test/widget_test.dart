import 'package:flutter_test/flutter_test.dart';
import 'package:lab16/main.dart';

void main() {
  testWidgets('renders reservation CRUD screen', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Reservas de Eventos'), findsOneWidget);
    expect(find.text('Crear reserva'), findsOneWidget);
  });
}
