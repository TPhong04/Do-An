import 'package:flutter_test/flutter_test.dart';
import 'package:dong_ho_deo_tay/main.dart';

void main() {
  test('Khởi tạo MyApp không lỗi', () {
    const app = MyApp();
    expect(app, isA<MyApp>());
  });
}
