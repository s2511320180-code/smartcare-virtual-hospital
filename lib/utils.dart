import 'package:intl/intl.dart';

String ymd(DateTime d) => DateFormat('yyyy-MM-dd', 'en_US').format(d);
String fmtDate(DateTime d) => DateFormat('d MMM yyyy', 'en_US').format(d);
String fmtTime(DateTime d) => DateFormat('HH:mm', 'en_US').format(d);
