// 이 파일의 역할: VICA Supervisor 앱이 기본 화면까지 렌더링되는지 확인합니다.

import 'package:flutter_test/flutter_test.dart';
import 'package:vica_supervisor/main.dart';

void main() {
  testWidgets('VICA Supervisor smoke test', (tester) async {
    await tester.pumpWidget(const VicaSupervisorApp());
    expect(find.text('현재 로봇 현황'), findsOneWidget);
  });
}
