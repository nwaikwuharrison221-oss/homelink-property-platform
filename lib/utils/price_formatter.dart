
import 'package:intl/intl.dart';

class PriceFormatter {
  static String format(int price, {String period = 'Year'}) {
    final formatter = NumberFormat('#,##0');
    return '₦${formatter.format(price)} / $period';
  }
}
