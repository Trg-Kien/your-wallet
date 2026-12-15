import 'package:chi_tieu/services/local_notification_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const notificationsChannel = MethodChannel(
    'dexterous.com/flutter/local_notifications',
  );
  const timezoneChannel = MethodChannel('flutter_timezone');

  final List<MethodCall> notificationCalls = <MethodCall>[];
  String mockTimezone = 'Unknown/Invalid_Zone';

  setUp(() {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    notificationCalls.clear();
    mockTimezone = 'Unknown/Invalid_Zone';

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationsChannel, (call) async {
          notificationCalls.add(call);
          switch (call.method) {
            case 'initialize':
              return true;
            case 'requestNotificationsPermission':
              return true;
            case 'show':
            case 'zonedSchedule':
            case 'cancel':
              return null;
            default:
              return null;
          }
        });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezoneChannel, (call) async {
          if (call.method == 'getLocalTimezone') {
            return mockTimezone;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(notificationsChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezoneChannel, null);
  });

  test('initialize falls back to tz.UTC when platform timezone is unknown', () async {
    mockTimezone = 'Mars/Olympus_Mons';

    await LocalNotificationService.initialize();

    expect(tz.local.name, tz.UTC.name);
    expect(
      notificationCalls.any((c) => c.method == 'initialize'),
      isTrue,
    );
  });

  test('initialize sets valid timezone when platform returns known IANA identifier', () async {
    mockTimezone = 'Asia/Ho_Chi_Minh';

    await LocalNotificationService.initialize();

    expect(tz.local.name, 'Asia/Ho_Chi_Minh');
  });

  test('initialize falls back to tz.UTC when timezone channel throws', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(timezoneChannel, (call) async {
          throw PlatformException(code: 'UNAVAILABLE', message: 'No timezone');
        });

    await LocalNotificationService.initialize();

    expect(tz.local.name, tz.UTC.name);
  });

  test('requestPermission, showBudgetWarning, scheduleDailyReminder, and cancelDailyReminder complete safely', () async {
    await LocalNotificationService.initialize();

    final granted = await LocalNotificationService.requestPermission();
    expect(granted, isTrue);

    await LocalNotificationService.showBudgetWarning(
      id: 101,
      title: 'Cảnh báo ngân sách',
      message: 'Đã chi 90% hạn mức Ăn uống',
    );

    await LocalNotificationService.scheduleDailyReminder(hour: 20, minute: 30);
    await LocalNotificationService.cancelDailyReminder();

    final methods = notificationCalls.map((c) => c.method).toList();
    expect(methods, contains('initialize'));
    expect(methods, contains('requestNotificationsPermission'));
    expect(methods, contains('show'));
    expect(methods, contains('zonedSchedule'));
    expect(methods, contains('cancel'));
  });
}
