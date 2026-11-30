import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uni_tn/features/community/data/community_post.dart';
import 'package:uni_tn/features/community/data/community_service.dart';
import 'package:uni_tn/features/community/presentation/pages/community_feed_page.dart';

void main() {
  testWidgets('signed-in community feed lays out without render errors', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = Timestamp.fromDate(DateTime.now());
    final post = CommunityPost(
      id: 'p1',
      postId: 'p1',
      authorId: 'u1',
      authorName: 'Test Student',
      university: 'University of Trento',
      fieldOfStudy: 'Computer Science',
      academicLevel: 'Year 3',
      content: 'Working on Raft #consensus today.',
      type: 'Discussion',
      likesCount: 3,
      commentsCount: 1,
      imageUrl: null,
      createdAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(home: CommunityFeedPage(service: _FakeService(posts: [post]))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Working on Raft #consensus today.'), findsOneWidget);
    expect(find.text('#consensus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening the inline community composer lays out cleanly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(home: CommunityFeedPage(service: _FakeService(posts: []))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('community_create_post')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('community_composer')), findsOneWidget);
    expect(find.byKey(const Key('post_text_field')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('opening the composer while the feed is scrolled lays out cleanly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = Timestamp.fromDate(DateTime.now());
    final posts = List<CommunityPost>.generate(12, (index) {
      return CommunityPost(
        id: 'p$index',
        postId: 'p$index',
        authorId: 'u1',
        authorName: 'Student $index',
        university: 'University of Trento',
        fieldOfStudy: '',
        academicLevel: '',
        content: 'Post number $index for the scroll test.',
        type: 'Discussion',
        likesCount: index,
        commentsCount: 0,
        createdAt: now,
      );
    });

    await tester.pumpWidget(
      MaterialApp(home: CommunityFeedPage(service: _FakeService(posts: posts))),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('community_create_post')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('community_composer')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('community filters and image post lay out cleanly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = Timestamp.fromDate(DateTime.now());
    final post = CommunityPost(
      id: 'p1',
      postId: 'p1',
      authorId: 'u1',
      authorName: 'A Very Long Student Name That Should Be Ellipsized',
      university: 'University of Trento - Department of Computer Science',
      fieldOfStudy: 'Computer Science',
      academicLevel: 'Year 3',
      content: 'Look at this #Campus photo.',
      type: 'Discussion',
      likesCount: 12,
      commentsCount: 4,
      imageUrl: 'https://res.cloudinary.com/demo/image/upload/v1/post.jpg',
      createdAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(home: CommunityFeedPage(service: _FakeService(posts: [post]))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Look at this #Campus photo.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('My University'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Discussions'));
    await tester.tap(find.text('Discussions'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('community_create_post')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('composer constrains itself when the parent width is unbounded', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: CommunityPostComposer(
              service: _FakeService(posts: []),
              initialType: 'Discussion',
              onCancel: () {},
              onPublished: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('publish_community_post')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('photo source sheet opens from the composer cleanly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(home: CommunityFeedPage(service: _FakeService(posts: []))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('community_create_post')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('add_photo_button')));
    await tester.tap(find.byKey(const Key('add_photo_button')));
    await tester.pumpAndSettle();

    expect(find.text('Choose from gallery'), findsOneWidget);
    expect(find.text('Take a photo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('composer survives keyboard view insets', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            viewInsets: const EdgeInsets.only(bottom: 320),
          ),
          child: child!,
        ),
        home: CommunityFeedPage(service: _FakeService(posts: [])),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('community_create_post')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('community_composer')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('community comments sheet lays out cleanly', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = Timestamp.fromDate(DateTime.now());
    final post = CommunityPost(
      id: 'p1',
      postId: 'p1',
      authorId: 'u1',
      authorName: 'Test Student',
      university: 'University of Trento',
      fieldOfStudy: '',
      academicLevel: '',
      content: 'Any notes for today?',
      type: 'Discussion',
      likesCount: 0,
      commentsCount: 1,
      createdAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(home: CommunityFeedPage(service: _FakeService(posts: [post]))),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Comments'));
    await tester.tap(find.byTooltip('Comments'));
    await tester.pumpAndSettle();

    expect(find.text('Comments'), findsOneWidget);
    expect(find.text('Nice work!'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeService extends CommunityService {
  _FakeService({required this.posts});

  final List<CommunityPost> posts;

  @override
  Stream<CommunityViewer?> watchViewer() =>
      Stream.value(const CommunityViewer(uid: 'u1', email: 'student@example.com'));

  @override
  Stream<CommunityProfile> watchProfile(String uid) =>
      Stream.value(const CommunityProfile(uid: 'u1', name: 'Test Student'));

  @override
  Stream<Set<String>> watchBookmarkedIds(String uid) =>
      Stream.value(const <String>{'p1'});

  @override
  Stream<List<CommunityPost>> watchPosts() => Stream.value(posts);

  @override
  Stream<bool> watchPostLike({required String postId, required String uid}) =>
      Stream.value(false);

  @override
  Stream<List<CommunityComment>> watchPostComments(String postId) => Stream.value([
        CommunityComment(
          id: 'c1',
          commentId: 'c1',
          authorId: 'u2',
          authorName: 'Peer Student',
          content: 'Nice work!',
          createdAt: Timestamp.fromDate(DateTime.now()),
        ),
      ]);
}
