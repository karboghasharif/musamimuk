import '../../../core/app_export.dart';
import '../models/size_preset.dart';

/// English preset names stay the stored id. The card shows the translation.
String localizedSizePresetName(String name) {
  const keys = <String, String>{
    'Square': 'lbl_square',
    'Landscape': 'lbl_size_landscape',
    'Portrait': 'lbl_portrait',
    'Instagram Post': 'lbl_size_instagram_post',
    'Instagram Portrait': 'lbl_size_instagram_portrait',
    'Instagram Reel': 'lbl_size_instagram_reel',
    'Facebook Story': 'lbl_size_facebook_story',
    'Facebook Post': 'lbl_size_facebook_post',
    'YouTube Thumbnail': 'lbl_size_youtube_thumb',
    'YouTube Channel Art': 'lbl_size_youtube_art',
    'Blog Post': 'lbl_size_blog',
    'Banner Ad': 'lbl_size_banner',
    'A4 Page': 'lbl_size_a4',
    'Business Card': 'lbl_size_card',
    'Resume': 'lbl_size_resume',
  };
  final key = keys[name];
  if (key == null) return name;
  final translated = key.tr;
  return translated == key ? name : translated;
}

const List<SizePreset> kDesignSizePresets = [
  SizePreset(
    name: 'Square',
    width: 1080,
    height: 1080,
    ratio: '1:1',
    category: 'Basic',
  ),
  SizePreset(
    name: 'Landscape',
    width: 1200,
    height: 800,
    ratio: '3:2',
    category: 'Basic',
  ),
  SizePreset(
    name: 'Portrait',
    width: 800,
    height: 1200,
    ratio: '2:3',
    category: 'Basic',
  ),
  SizePreset(
    name: 'Instagram Post',
    width: 1080,
    height: 1080,
    ratio: '1:1',
    category: 'Instagram',
  ),
  SizePreset(
    name: 'Instagram Portrait',
    width: 1080,
    height: 1350,
    ratio: '4:5',
    category: 'Instagram',
  ),
  SizePreset(
    name: 'Instagram Reel',
    width: 1080,
    height: 1920,
    ratio: '9:16',
    category: 'Instagram',
  ),
  SizePreset(
    name: 'Facebook Story',
    width: 1080,
    height: 1920,
    ratio: '9:16',
    category: 'Facebook',
  ),
  SizePreset(
    name: 'Facebook Post',
    width: 1200,
    height: 630,
    ratio: '1.91:1',
    category: 'Facebook',
  ),
  SizePreset(
    name: 'YouTube Thumbnail',
    width: 1280,
    height: 720,
    ratio: '16:9',
    category: 'YouTube',
  ),
  SizePreset(
    name: 'YouTube Channel Art',
    width: 2560,
    height: 1440,
    ratio: '16:9',
    category: 'YouTube',
  ),
  SizePreset(
    name: 'Blog Post',
    width: 1200,
    height: 675,
    ratio: '16:9',
    category: 'Web',
  ),
  SizePreset(
    name: 'Banner Ad',
    width: 728,
    height: 90,
    ratio: '728:90',
    category: 'Web',
  ),
  SizePreset(
    name: 'A4 Page',
    width: 2480,
    height: 3508,
    ratio: '1:1.414',
    category: 'Print',
  ),
  SizePreset(
    name: 'Business Card',
    width: 1050,
    height: 600,
    ratio: '3.5:2',
    category: 'Print',
  ),
  SizePreset(
    name: 'Resume',
    width: 2480,
    height: 3508,
    ratio: '1:1.414',
    category: 'Print',
  ),
];
