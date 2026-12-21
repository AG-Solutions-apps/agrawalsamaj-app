import 'image_url_helper.dart';

class EventModel {
  final int id;
  final String eventName;
  final String? eventImage;
  final String? eventTime;
  final String? eventDate;
  final String? eventDes;
  final String? eventAddress;
  final String? eventType;
  final String? eventButtonText;
  final String? eventButtonTextUrl;
  final String? eventFor;

  const EventModel({
    required this.id,
    required this.eventName,
    this.eventImage,
    this.eventTime,
    this.eventDate,
    this.eventDes,
    this.eventAddress,
    this.eventType,
    this.eventButtonText,
    this.eventButtonTextUrl,
    this.eventFor,
  });

  List<String> get eventTypesList {
    if (eventType == null || eventType!.isEmpty) return const [];
    return eventType!
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      id: _parseInt(json['id']) ?? 0,
      eventName: _parseString(json['event_name']) ?? 'Community Event',
      eventImage: _parseString(json['event_image']),
      eventTime: _parseString(json['event_time']),
      eventDate: _parseString(json['event_date']),
      eventDes: _parseString(json['event_des']),
      eventAddress: _parseString(json['event_address']),
      eventType: _parseString(json['event_type']),
      eventButtonText: _parseString(json['event_button_text']),
      eventButtonTextUrl: _parseString(json['event_button_text_url']),
      eventFor: _parseString(json['event_for']),
    );
  }
}

class EventsResponse {
  final List<EventModel> events;
  final ImageUrlSet imageUrls;

  const EventsResponse({
    required this.events,
    required this.imageUrls,
  });

  factory EventsResponse.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final events = <EventModel>[];
    if (rawData is List) {
      for (final item in rawData) {
        if (item is Map) {
          events.add(EventModel.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }

    return EventsResponse(
      events: events,
      imageUrls: ImageUrlSet.fromApiList(
        json['image_url'],
        targetKey: 'Event',
      ),
    );
  }
}

int? _parseInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String? _parseString(dynamic value) {
  if (value == null) return null;
  final s = value.toString().trim();
  return s.isEmpty ? null : s;
}
