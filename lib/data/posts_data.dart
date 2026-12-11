// Demo photo posts for the Home feed. Swap for the posts API when the NestJS backend lands.

import 'package:material_ui/material_ui.dart';

import 'photo_edit.dart';
import 'social_data.dart';

/// Creators who have a story up right now (their avatars get the colourful ring).
const storyIds = {'priya', 'zara', 'dev', 'meera', 'sana'};

bool hasStory(String creatorId) => storyIds.contains(creatorId);

class Post {
  final String id, creatorId, img, caption, when;
  final int likes, tips;
  final double focusY;

  /// My own posts keep their edits (crop, filters, text, stickers, drawing).
  final PhotoEdit? edit;
  final bool premium, comments, tipsOn;
  const Post(
    this.id,
    this.creatorId,
    this.img,
    this.caption,
    this.when,
    this.likes,
    this.tips, {
    this.focusY = -.2,
    this.edit,
    this.premium = false,
    this.comments = true,
    this.tipsOn = true,
  });
  Creator get creator => creatorById(creatorId) ?? creators.first;
}

const demoPosts = <Post>[
  Post('p1', 'priya', 'assets/img/priya.jpg', 'Soundcheck before tonight’s live 🎸 Drop your requests below, I’ll play the top 3!', '2h', 18420, 312),
  Post('p2', 'zara', 'assets/img/zara.jpg', 'New look for Friday’s subscriber live ✨', '4h', 9310, 128),
  Post('p3', 'dev', 'assets/img/dev.jpg', 'Garba practice turned into a full session 💃', '6h', 12760, 201),
  Post('p4', 'meera', 'assets/img/meera.jpg', 'Filter coffee and a quick masala dosa demo at 8 PM ☕️', '9h', 6034, 77, focusY: 0),
  Post('p5', 'kabir', 'assets/img/kabir2.jpg', 'Café chat tonight: ask me anything about moving cities.', '12h', 7205, 95),
  Post('p6', 'sana', 'assets/img/sana.jpg', '20 minute morning flow. Who’s joining tomorrow at 7? 🧘‍♀️', '1d', 10480, 140),
  Post('p7', 'crew', 'assets/img/crew.jpg', 'Squad night. BGMI scrims start at 10 🎮', '1d', 15890, 233, focusY: 0),
  Post('p8', 'rahul', 'assets/img/rahul.jpg', 'Roast night was wild. Clips on my reels 😂', '2d', 8120, 64),
  Post('p9', 'ananya', 'assets/img/ananya.jpg', 'Day 41 of UPSC prep. Focus room opens at 6 AM 📚', '2d', 4310, 41),
];

/// Posts this user made from the Go live menu (device-local until the backend lands).
class MyPosts extends ChangeNotifier {
  static final MyPosts I = MyPosts._();
  MyPosts._();
  final List<Post> items = [];

  /// Photo of my story, if I shared one (my avatar gets the story ring).
  String? story;
  bool get hasStory => story != null;

  void addStory(String img) {
    story = img;
    notifyListeners();
  }

  void add(String img, String caption, {PhotoEdit? edit, bool premium = false, bool comments = true, bool tips = true}) {
    items.insert(
      0,
      Post('me-${DateTime.now().millisecondsSinceEpoch}', 'me', img, caption, 'now', 0, 0, edit: edit, premium: premium, comments: comments, tipsOn: tips),
    );
    notifyListeners();
  }
}
