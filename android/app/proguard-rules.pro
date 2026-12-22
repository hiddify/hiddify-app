# Added to the release build's R8 rules by the Flutter Gradle plugin (it reads this file when it
# exists).

# The Wire gRPC stubs of the core's API (generated from src/main/protos). Wire's
# GrpcClient.create(CoreClient::class) finds the GrpcCoreClient class by name with reflection;
# R8 renamed it in release builds, so those calls failed only in release (hiddify-app#2949, and
# the service's own start without the app). The app builds GrpcCoreClient directly, and this
# keeps the classes so no other use of create() can break the same way.
-keep class com.hiddify.core.api.** { *; }
