import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/widgets/number_stepper.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final calls = <double?>[];

  setUp(calls.clear);

  Widget host({
    required double? value,
    double step = 2.5,
    double min = 0,
    bool allowDecimals = true,
    bool allowEmpty = false,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: NumberStepper(
            value: value,
            step: step,
            min: min,
            allowDecimals: allowDecimals,
            allowEmpty: allowEmpty,
            onChanged: calls.add,
          ),
        ),
      ),
    );
  }

  testWidgets('muestra el valor sin decimales innecesarios', (tester) async {
    await tester.pumpWidget(host(value: 55));
    expect(find.text('55'), findsOneWidget);

    await tester.pumpWidget(host(value: 17.5));
    expect(find.text('17.5'), findsOneWidget);
  });

  testWidgets('el botón + suma el incremento', (tester) async {
    await tester.pumpWidget(host(value: 55));

    await tester.tap(find.byTooltip('Sumar'));
    await tester.pump();

    expect(calls, [57.5]);
    expect(find.text('57.5'), findsOneWidget);
  });

  testWidgets('el botón − resta el incremento', (tester) async {
    await tester.pumpWidget(host(value: 55));

    await tester.tap(find.byTooltip('Restar'));
    await tester.pump();

    expect(calls, [52.5]);
  });

  testWidgets('no baja del mínimo cuando no admite vacío', (tester) async {
    await tester.pumpWidget(
      host(value: 1, step: 1, min: 1, allowDecimals: false),
    );

    await tester.tap(find.byTooltip('Restar'));
    await tester.pump();

    expect(calls, isEmpty);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('con valor opcional, restar desde el mínimo lo deja vacío', (
    tester,
  ) async {
    await tester.pumpWidget(host(value: 0, allowEmpty: true));

    await tester.tap(find.byTooltip('Restar'));
    await tester.pump();

    expect(calls, [null]);
  });

  testWidgets('con el valor vacío, + empieza en el incremento', (tester) async {
    await tester.pumpWidget(host(value: null, allowEmpty: true));

    await tester.tap(find.byTooltip('Sumar'));
    await tester.pump();

    expect(calls, [2.5]);
  });

  testWidgets('escribir un número lo informa, aceptando coma decimal', (
    tester,
  ) async {
    await tester.pumpWidget(host(value: 55));

    await tester.enterText(find.byType(TextField), '12,5');
    await tester.pump();

    expect(calls.last, 12.5);
  });

  testWidgets(
    'un valor menor al mínimo no se informa y al salir vuelve al último válido',
    (tester) async {
      await tester.pumpWidget(
        host(value: 5, step: 1, min: 1, allowDecimals: false),
      );

      await tester.enterText(find.byType(TextField), '0');
      await tester.pump();
      expect(calls, isEmpty);

      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();

      expect(find.text('5'), findsOneWidget);
    },
  );

  testWidgets('si el valor cambia desde afuera, el campo lo refleja', (
    tester,
  ) async {
    await tester.pumpWidget(host(value: 55));

    await tester.pumpWidget(host(value: 60));

    expect(find.text('60'), findsOneWidget);
  });
}
