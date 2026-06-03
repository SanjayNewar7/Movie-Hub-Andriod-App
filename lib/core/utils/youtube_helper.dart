class YoutubeHelper {
  static String getVideoId(String youtubeUrl) {
    // Handle different YouTube URL formats
    try {
      if (youtubeUrl.contains('youtu.be/')) {
        // Format: https://youtu.be/VIDEO_ID
        return youtubeUrl.split('youtu.be/')[1].split('?')[0].split('&')[0];
      } else if (youtubeUrl.contains('v=')) {
        // Format: https://www.youtube.com/watch?v=VIDEO_ID
        final uri = Uri.parse(youtubeUrl);
        return uri.queryParameters['v'] ?? '';
      } else if (youtubeUrl.contains('/embed/')) {
        // Format: https://www.youtube.com/embed/VIDEO_ID
        return youtubeUrl.split('/embed/')[1].split('?')[0];
      } else if (youtubeUrl.contains('/v/')) {
        // Format: https://www.youtube.com/v/VIDEO_ID
        return youtubeUrl.split('/v/')[1].split('?')[0];
      }
    } catch (e) {
      return '';
    }
    return '';
  }

  static String getThumbnailUrl(String videoId) {
    return 'https://img.youtube.com/vi/$videoId/hqdefault.jpg';
  }

  static String getHighQualityThumbnail(String videoId) {
    return 'https://img.youtube.com/vi/$videoId/maxresdefault.jpg';
  }

  static String getEmbedUrl(String videoId) {
    return 'https://www.youtube.com/embed/$videoId';
  }
}