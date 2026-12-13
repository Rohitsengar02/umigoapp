import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:umigo/billing/coin_store.dart';
import 'package:umigo/data/demo_data.dart';
import 'package:umigo/state/app_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('block, unblock and account wipe', () async {
    SharedPreferences.setMockInitialValues({});
    final st = AppState.I;
    await st.load();
    st.toggleFollow('c1', 'Ananya');
    st.block('c1', 'Ananya');
    expect(st.isBlocked('c1'), isTrue);
    expect(st.isFollowing('c1'), isFalse, reason: 'blocking also unfollows');
    st.unblock('c1');
    expect(st.isBlocked('c1'), isFalse);

    st.block('c2', 'Kabir');
    st.acceptTerms();
    final oldId = st.userId;
    await st.wipeLocalAccount();
    expect(st.blocked, isEmpty);
    expect(st.coins, 0);
    expect(st.termsAcceptedAt, 0);
    expect(st.loggedIn, isFalse);
    expect(st.userId, isNot(oldId), reason: 'a deleted account gets a fresh id');
  });

  test('every coin pack has a store product id', () {
    final ids = coinPacks.map(CoinStore.productId).toSet();
    expect(ids.length, coinPacks.length);
    expect(ids, contains('umigo.coins.3000'));
  });
}
