import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/referral.dart';
import '../data/watch_thumbs.dart';

/// Default live server addresses. Override at build time:
///   flutter build apk --dart-define=TOKEN_URL=https://live.example.com/api
/// or change them inside the app: Profile > Live server.
const _defaultTokenUrl = String.fromEnvironment('TOKEN_URL', defaultValue: 'https://umigo-token.onrender.com');

/// One global store for the demo: wallet, profile and server settings.
class AppState extends ChangeNotifier {
  AppState._();
  static final AppState I = AppState._();

  SharedPreferences? _p;

  bool loggedIn = false;
  String name = 'Aarav Mehta';
  String username = 'aarav.live';
  late String userId;
  int coins = 12450;
  int diamonds = 48210;
  int level = 12;
  int xp = 2340;
  List<String> interests = ['Music', 'Gaming'];
  bool checkedInToday = false;

  /// Token server base URL, e.g. https://live.example.com/api . Empty means demo mode.
  String tokenUrl = _defaultTokenUrl;

  bool get serverConfigured => tokenUrl.trim().isNotEmpty;

  final List<String> history = []; // newest first, simple log of wallet actions

  /// Hosts this user follows: hostId -> display name.
  final Map<String, String> following = {};

  /// Lives this user watched, newest first: "hostId|hostName|title|epochMs".
  final List<String> watched = [];

  /// Paid things this user opened: `chat:creatorId`, `live:hostId`. Client-side
  /// until the backend keeps the ledger.
  final Set<String> unlocked = {};

  /// Creators this user subscribes to.
  final Set<String> subscribed = {};
  final Set<String> likedReels = {};
  final Set<String> savedReels = {};
  final Set<String> likedPosts = {};
  final Set<String> savedPosts = {};

  /// Hosts I favourited / asked to be notified about when they go live.
  final Set<String> favHosts = {};
  final Set<String> notifyHosts = {};

  /// Chats I muted (creator ids): no unread badge for them.
  final Set<String> mutedChats = {};

  /// Cards I removed from a sidebar page: `page:id`. `page:real` means I removed my own
  /// items there, so the page stays empty instead of going back to the demo ones.
  final Set<String> removedCards = {};

  /// Umigo Premium: which plan, and until when (epoch ms, 0 = never).
  String premiumPlan = '';
  int premiumUntil = 0;
  bool get isPremium => premiumUntil > DateTime.now().millisecondsSinceEpoch;

  /// Refer & earn: the code I signed up with, whether this phone already used one (kept
  /// when the account is deleted, so it can't be used again), and friends I was paid for.
  String invitedBy = '';
  bool inviteUsed = false;
  final List<ReferredFriend> referredFriends = [];

  /// People I blocked: userId -> display name. Their chat, posts, reels and
  /// profile are hidden from me.
  final Map<String, String> blocked = {};

  /// When I accepted the Terms and Community Guidelines (epoch ms, 0 = never).
  int termsAcceptedAt = 0;

  /// My own profile settings.
  bool privateAccount = false;

  /// App theme: false = light (white), true = dark.
  bool darkMode = false;
  String bio = 'Singing, chatting and PK battles · Jaipur';
  String liveDays = 'Mon–Fri';
  String liveTime = '9:00 PM';
  int myChatPrice = 29;
  int mySubPrice = 199;

  Future<void> load() async {
    try {
      _p = await SharedPreferences.getInstance();
    } catch (_) {}
    final p = _p;
    userId = p?.getString('uid') ?? 'u${Random().nextInt(899999) + 100000}';
    p?.setString('uid', userId);
    if (p == null) return;
    loggedIn = p.getBool('loggedIn') ?? false;
    name = p.getString('name') ?? name;
    username = p.getString('username') ?? username;
    coins = p.getInt('coins') ?? coins;
    diamonds = p.getInt('diamonds') ?? diamonds;
    final savedUrl = p.getString('tokenUrl') ?? '';
    if (savedUrl.isNotEmpty) tokenUrl = savedUrl; // empty means "never set", so use the built-in server
    interests = p.getStringList('interests') ?? interests;
    for (final f in p.getStringList('following') ?? const <String>[]) {
      final i = f.indexOf('|');
      if (i > 0) following[f.substring(0, i)] = f.substring(i + 1);
    }
    watched.addAll(p.getStringList('watched') ?? const <String>[]);
    unlocked.addAll(p.getStringList('unlocked') ?? const <String>[]);
    subscribed.addAll(p.getStringList('subscribed') ?? const <String>[]);
    likedReels.addAll(p.getStringList('likedReels') ?? const <String>[]);
    savedReels.addAll(p.getStringList('savedReels') ?? const <String>[]);
    likedPosts.addAll(p.getStringList('likedPosts') ?? const <String>[]);
    favHosts.addAll(p.getStringList('favHosts') ?? const <String>[]);
    notifyHosts.addAll(p.getStringList('notifyHosts') ?? const <String>[]);
    savedPosts.addAll(p.getStringList('savedPosts') ?? const <String>[]);
    removedCards.addAll(p.getStringList('removedCards') ?? const <String>[]);
    mutedChats.addAll(p.getStringList('mutedChats') ?? const <String>[]);
    premiumPlan = p.getString('premiumPlan') ?? '';
    premiumUntil = p.getInt('premiumUntil') ?? 0;
    invitedBy = p.getString('invitedBy') ?? '';
    inviteUsed = p.getBool('inviteUsed') ?? false;
    referredFriends.addAll((p.getStringList('referredFriends') ?? const <String>[]).map(ReferredFriend.parse).nonNulls);
    WatchThumbs.I.load();
    for (final b in p.getStringList('blocked') ?? const <String>[]) {
      final i = b.indexOf('|');
      if (i > 0) blocked[b.substring(0, i)] = b.substring(i + 1);
    }
    termsAcceptedAt = p.getInt('termsAcceptedAt') ?? 0;
    privateAccount = p.getBool('privateAccount') ?? false;
    darkMode = p.getBool('darkMode') ?? false;
    bio = p.getString('bio') ?? bio;
    liveDays = p.getString('liveDays') ?? liveDays;
    liveTime = p.getString('liveTime') ?? liveTime;
    myChatPrice = p.getInt('myChatPrice') ?? myChatPrice;
    mySubPrice = p.getInt('mySubPrice') ?? mySubPrice;
  }

  void _save() {
    final p = _p;
    if (p == null) return;
    p.setBool('loggedIn', loggedIn);
    p.setString('name', name);
    p.setString('username', username);
    p.setInt('coins', coins);
    p.setInt('diamonds', diamonds);
    p.setString('tokenUrl', tokenUrl);
    p.setStringList('interests', interests);
    p.setStringList('following', [for (final e in following.entries) '${e.key}|${e.value}']);
    p.setStringList('watched', watched);
    p.setStringList('unlocked', unlocked.toList());
    p.setStringList('subscribed', subscribed.toList());
    p.setStringList('likedReels', likedReels.toList());
    p.setStringList('savedReels', savedReels.toList());
    p.setStringList('likedPosts', likedPosts.toList());
    p.setStringList('favHosts', favHosts.toList());
    p.setStringList('notifyHosts', notifyHosts.toList());
    p.setStringList('savedPosts', savedPosts.toList());
    p.setStringList('removedCards', removedCards.toList());
    p.setStringList('mutedChats', mutedChats.toList());
    p.setString('premiumPlan', premiumPlan);
    p.setInt('premiumUntil', premiumUntil);
    p.setString('invitedBy', invitedBy);
    p.setBool('inviteUsed', inviteUsed);
    p.setStringList('referredFriends', [for (final f in referredFriends) '$f']);
    p.setStringList('blocked', [for (final e in blocked.entries) '${e.key}|${e.value.replaceAll('|', ' ')}']);
    p.setInt('termsAcceptedAt', termsAcceptedAt);
    p.setBool('privateAccount', privateAccount);
    p.setBool('darkMode', darkMode);
    p.setString('bio', bio);
    p.setString('liveDays', liveDays);
    p.setString('liveTime', liveTime);
    p.setInt('myChatPrice', myChatPrice);
    p.setInt('mySubPrice', mySubPrice);
  }

  void setDarkMode(bool v) {
    darkMode = v;
    _save();
    notifyListeners();
  }

  bool isBlocked(String id) => id.isNotEmpty && blocked.containsKey(id);

  void block(String id, String name) {
    if (id.isEmpty) return;
    blocked[id] = name;
    following.remove(id);
    favHosts.remove(id);
    notifyHosts.remove(id);
    _save();
    notifyListeners();
  }

  void unblock(String id) {
    blocked.remove(id);
    _save();
    notifyListeners();
  }

  void acceptTerms() {
    termsAcceptedAt = DateTime.now().millisecondsSinceEpoch;
    _save();
    notifyListeners();
  }

  /// Coins bought through the App Store / Google Play.
  void addPurchasedCoins(int amount, String productId) {
    coins += amount;
    history.insert(0, 'Bought $amount coins ($productId)');
    _save();
    notifyListeners();
  }

  /// Deletes this account from this phone: profile, wallet, follows, history,
  /// blocks and settings. The server side is asked to delete too (see
  /// AccountApi.deleteAccount); this wipe runs even when the server is offline.
  Future<void> wipeLocalAccount() async {
    final p = _p;
    await p?.clear();
    loggedIn = false;
    name = '';
    username = '';
    coins = 0;
    diamonds = 0;
    level = 1;
    xp = 0;
    interests = [];
    following.clear();
    watched.clear();
    unlocked.clear();
    subscribed.clear();
    likedReels.clear();
    savedReels.clear();
    likedPosts.clear();
    savedPosts.clear();
    favHosts.clear();
    notifyHosts.clear();
    removedCards.clear();
    mutedChats.clear();
    premiumPlan = '';
    premiumUntil = 0;
    invitedBy = '';
    referredFriends.clear();
    if (inviteUsed) p?.setBool('inviteUsed', true);
    WatchThumbs.I.clear();
    blocked.clear();
    history.clear();
    termsAcceptedAt = 0;
    userId = 'u${Random().nextInt(899999) + 100000}';
    p?.setString('uid', userId);
    notifyListeners();
  }

  bool isRemoved(String page, String id) => removedCards.contains('$page:$id');

  /// Takes a card off [page]; [undoRemove] puts it back.
  void removeCard(String page, String id) {
    removedCards.add('$page:$id');
    _save();
    notifyListeners();
  }

  void undoRemove(String page, String id) {
    removedCards.remove('$page:$id');
    _save();
    notifyListeners();
  }

  /// Takes one live out of Watch history and returns its entry, so it can be put back.
  String? removeWatched(String hostId) {
    final i = watched.indexWhere((w) => w.startsWith('$hostId|'));
    if (i < 0) return null;
    final entry = watched.removeAt(i);
    removeCard('history', 'real');
    return entry;
  }

  void restoreWatched(String entry) {
    watched
      ..add(entry)
      ..sort((a, b) => (int.tryParse(b.split('|').last) ?? 0).compareTo(int.tryParse(a.split('|').last) ?? 0));
    _save();
    notifyListeners();
  }

  void clearWatched() {
    watched.clear();
    WatchThumbs.I.clear();
    removeCard('history', 'real');
  }

  /// Turns Umigo Premium on, or adds [days] to it, and credits the plan's bonus coins.
  void startPremium(String plan, int days, int bonus) {
    final now = DateTime.now().millisecondsSinceEpoch;
    premiumUntil = max(premiumUntil, now) + Duration(days: days).inMilliseconds;
    premiumPlan = plan;
    coins += bonus;
    history.insert(0, 'Started Umigo Premium ($plan)');
    _save();
    notifyListeners();
  }

  /// Signs up with a friend's invite [code] (checked by Referral.problem first).
  void useInvite(String code) {
    if (inviteUsed) return;
    invitedBy = code;
    inviteUsed = true;
    coins += kFriendCoins;
    history.insert(0, 'Invite code $code: +$kFriendCoins coins');
    _save();
    notifyListeners();
  }

  /// Pays me once for each friend in [list] I was not paid for yet. Returns how many.
  int addReferredFriends(List<ReferredFriend> list) {
    var n = 0;
    for (final f in list) {
      if (referredFriends.length >= kReferralMax) break;
      if (referredFriends.any((x) => x.id == f.id)) continue;
      referredFriends.insert(0, f);
      coins += kReferrerCoins;
      history.insert(0, '${f.name} joined with your code: +$kReferrerCoins coins');
      n++;
    }
    if (n > 0) {
      _save();
      notifyListeners();
    }
    return n;
  }

  bool isUnlocked(String key) => unlocked.contains(key);

  /// Pays [price] coins once to open [key]. Returns false when the wallet is short.
  bool unlock(String key, int price) {
    if (unlocked.contains(key)) return true;
    if (price > 0 && !spend(price)) return false;
    unlocked.add(key);
    _save();
    notifyListeners();
    return true;
  }

  bool isSubscribed(String id) => subscribed.contains(id);

  bool subscribe(String id, int price) {
    if (subscribed.contains(id)) return true;
    if (!spend(price)) return false;
    subscribed.add(id);
    _save();
    notifyListeners();
    return true;
  }

  void unsubscribe(String id) {
    subscribed.remove(id);
    _save();
    notifyListeners();
  }

  void toggleIn(Set<String> set, String id) {
    set.contains(id) ? set.remove(id) : set.add(id);
    // favouriting someone again brings them back to My favourite
    if (identical(set, favHosts) && set.contains(id)) removedCards.remove('favourite:$id');
    _save();
    notifyListeners();
  }

  void updateProfile({bool? privateAccount, String? bio, String? liveDays, String? liveTime, int? chatPrice, int? subPrice}) {
    if (privateAccount != null) this.privateAccount = privateAccount;
    if (bio != null) this.bio = bio;
    if (liveDays != null) this.liveDays = liveDays;
    if (liveTime != null) this.liveTime = liveTime;
    if (chatPrice != null) myChatPrice = chatPrice;
    if (subPrice != null) mySubPrice = subPrice;
    _save();
    notifyListeners();
  }

  bool isFollowing(String hostId) => following.containsKey(hostId);

  void toggleFollow(String hostId, String hostName) {
    if (hostId.isEmpty) return;
    following.containsKey(hostId) ? following.remove(hostId) : following[hostId] = hostName;
    if (following.containsKey(hostId)) removedCards.remove('favourite:$hostId');
    _save();
    notifyListeners();
  }

  void addWatched(String hostId, String hostName, String title) {
    if (hostId.isEmpty) return;
    watched.removeWhere((w) => w.startsWith('$hostId|'));
    watched.insert(0, '$hostId|$hostName|${title.replaceAll('|', ' ')}|${DateTime.now().millisecondsSinceEpoch}');
    if (watched.length > 50) watched.removeLast();
    _save();
    notifyListeners();
  }

  String get firstName => name.trim().split(' ').first;
  String get displayId => '1${userId.hashCode.abs().toString().padLeft(7, '0').substring(0, 7)}';

  void login({String? asName}) {
    loggedIn = true;
    if (asName != null && asName.trim().isNotEmpty) name = asName.trim();
    _save();
    notifyListeners();
  }

  void register({required String name, required String username, required List<String> interests}) {
    this.name = name;
    this.username = username;
    this.interests = interests;
    loggedIn = true;
    _save();
    notifyListeners();
  }

  void logout() {
    loggedIn = false;
    _save();
    notifyListeners();
  }

  bool spend(int amount) {
    if (amount > coins) return false;
    coins -= amount;
    xp += amount ~/ 2;
    _save();
    notifyListeners();
    return true;
  }

  void addCoins(int amount) {
    coins += amount;
    _save();
    notifyListeners();
  }

  void addDiamonds(int amount) {
    diamonds += amount;
    _save();
    notifyListeners();
  }

  bool withdraw(int rupees) {
    final need = rupees * 10;
    if (need > diamonds) return false;
    diamonds -= need;
    _save();
    notifyListeners();
    return true;
  }

  void checkIn() {
    if (checkedInToday) return;
    checkedInToday = true;
    coins += 10;
    _save();
    notifyListeners();
  }

  void setServer(String token) {
    tokenUrl = token.trim().replaceAll(RegExp(r'/+$'), '');
    _save();
    notifyListeners();
  }
}
