import 'dart:io';

import '../models/forum.dart';

/// Values of the create/edit post form, with the same rules and messages as
/// Django's ForumForm, so most mistakes are caught before the request is sent.
class ForumFormData {
  static const titleMaxLength = 300;
  static const descriptionMaxLength = 5000;
  static const maxImageBytes = 5 * 1024 * 1024;
  static const allowedImageExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  String title;
  String description;
  String? topic; // a ForumTopic.value
  File? image; // newly picked photo
  bool removeImage; // edit only: delete the current photo

  ForumFormData({
    this.title = '',
    this.description = '',
    this.topic,
    this.image,
    this.removeImage = false,
  });

  /// Pre-fills the edit form. Needs a member view, because visitors get no description.
  factory ForumFormData.fromForum(Forum forum) => ForumFormData(
        title: forum.title,
        description: forum.description ?? '',
        topic: forum.topic,
      );

  // Validators fit TextFormField / DropdownButtonFormField directly.
  static String? validateTitle(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Title can’t be empty';
    if (text.length > titleMaxLength) {
      return 'Title must be $titleMaxLength characters or fewer.';
    }
    return null;
  }

  static String? validateDescription(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Description can’t be empty';
    if (text.length > descriptionMaxLength) {
      return 'Description must be $descriptionMaxLength characters or fewer.';
    }
    return null;
  }

  static String? validateTopic(String? value) {
    if (value == null || value.isEmpty) return 'Select a topic';
    return null;
  }

  static String? validateImage(File? image) {
    if (image == null) return null;
    final path = image.path.toLowerCase();
    final extension = path.contains('.') ? path.split('.').last : '';
    if (!allowedImageExtensions.contains(extension)) {
      return 'Upload a JPG, JPEG, PNG, or WEBP image.';
    }
    if (image.lengthSync() > maxImageBytes) {
      return 'Image must be 5 MB or smaller.';
    }
    return null;
  }

  /// Field name -> message, using the same keys the API uses. Empty means valid.
  Map<String, String> validate() {
    final errors = <String, String>{};
    final titleError = validateTitle(title);
    final descriptionError = validateDescription(description);
    final topicError = validateTopic(topic);
    final imageError = validateImage(image);
    if (titleError != null) errors['title'] = titleError;
    if (descriptionError != null) errors['description'] = descriptionError;
    if (topicError != null) errors['topic'] = topicError;
    if (imageError != null) errors['image'] = imageError;
    return errors;
  }

  /// Text fields for the request body. Send them as multipart fields when
  /// uploading an image (add the file with MultipartFile.fromPath('image', ...),
  /// which sets the content type the server checks), or as JSON when there is none.
  Map<String, String> toFields() => {
        'title': title.trim(),
        'description': description.trim(),
        'topic': topic ?? '',
        if (removeImage && image == null) 'remove_image': 'true',
      };
}
