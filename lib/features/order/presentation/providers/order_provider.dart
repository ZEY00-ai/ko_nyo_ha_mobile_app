import 'package:supabase_flutter/supabase_flutter.dart';

Stream<List<Map<String, dynamic>>> ordersProvider() {
  return Supabase.instance.client
      .from('orders')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false);
}
