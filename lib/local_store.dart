export 'local_store_stub.dart'
    if (dart.library.io) 'local_store_mobile.dart'
    if (dart.library.html) 'local_store_web.dart';
