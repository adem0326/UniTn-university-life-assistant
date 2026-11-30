import 'resource_item.dart';

List<ResourceItem> filterResources(List<ResourceItem> resources, String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) {
    return List<ResourceItem>.unmodifiable(resources);
  }

  return resources
      .where(
        (resource) =>
            resource.title.toLowerCase().contains(normalized) ||
            resource.uploadedBy.toLowerCase().contains(normalized),
      )
      .toList(growable: false);
}
