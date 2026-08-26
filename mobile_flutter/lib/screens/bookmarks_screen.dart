import 'package:flutter/material.dart';
import 'package:mobile_flutter/main.dart';

import 'package:provider/provider.dart';
import 'package:mobile_flutter/providers/app_state.dart';

class BookmarksScreen extends StatefulWidget {
  final String videoId;

  const BookmarksScreen({Key? key, required this.videoId}) : super(key: key);

  @override
  _BookmarksScreenState createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AppState>(context, listen: false).fetchBookmarks();
    });
  }

  String _formatTime(int seconds) {
    int minutes = seconds ~/ 60;
    int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final bookmarks = appState.bookmarks ?? [];

    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        title: Text('Bookmarks'),
        backgroundColor: appBackground,
        elevation: 0,
      ),
      body: appState.isLoadingBookmarks
          ? Center(child: CircularProgressIndicator(color: appPrimary))
          : bookmarks.isEmpty
              ? Center(child: Text('No bookmarks found', style: TextStyle(color: appText.withOpacity(0.5))))
              : ListView.builder(
                  padding: EdgeInsets.all(24),
                  itemCount: bookmarks.length,
                  itemBuilder: (context, index) {
                    final b = bookmarks[index];
          return Card(
            color: appSurface,
            margin: EdgeInsets.only(bottom: 16),
            child: ListTile(
              leading: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(color: appPrimary.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                child: Icon(Icons.bookmark, color: appPrimary),
              ),
              title: Text(b['title'] ?? 'Bookmark', style: TextStyle(color: appText)),
              subtitle: Text('Timestamp: ${_formatTime(b['timestampSec'] ?? 0)}', style: TextStyle(color: appText.withOpacity(0.5))),
              trailing: IconButton(
                icon: Icon(Icons.play_circle_fill, color: appPrimary),
                onPressed: () {
                  Navigator.pop(context, b['timestampSec']); // Return timestamp to video player
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
