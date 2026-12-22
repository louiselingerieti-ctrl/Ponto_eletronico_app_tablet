import 'browser_fetch.dart';
import 'device_http_transport.dart';
import 'web_device_http_transport.dart';

DeviceHttpTransport createDefaultDeviceHttpTransport() => WebDeviceHttpTransport(fetch: browserFetch);
