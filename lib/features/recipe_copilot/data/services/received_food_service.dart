import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReceivedFoodService {
  ReceivedFoodService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<List<Map<String, String>>> getCompletedReceivedFoods() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return const [];

    final reservations = await _firestore
        .collection('reservations')
        .where('claimerId', isEqualTo: userId)
        .where('status', isEqualTo: 'completed')
        .get();

    final receivedFoods = <Map<String, String>>[];
    for (final reservation in reservations.docs) {
      final listingId = reservation.data()['listingId'] as String?;
      if (listingId == null || listingId.isEmpty) continue;

      final listing =
          await _firestore.collection('food_listings').doc(listingId).get();
      final data = listing.data();
      if (data == null) continue;

      final title = data['title'] as String? ?? '';
      if (title.isEmpty) continue;
      final quantity = data['quantity']?.toString() ?? '';
      final unit = data['unit'] as String? ?? '';
      final allergens = (data['allergenTags'] as List<dynamic>? ?? const [])
          .map((tag) => tag.toString())
          .toList();
      receivedFoods.add({
        'name': title,
        'description': data['description'] as String? ?? '',
        'qty': [quantity, unit].where((part) => part.isNotEmpty).join(' '),
        'allergens': allergens.join(', '),
      });
    }
    return receivedFoods;
  }
}
