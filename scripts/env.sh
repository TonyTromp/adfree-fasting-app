# Shared environment for the build and deploy scripts. Sourced, not executed.
# Override any of these in your shell if your install lives elsewhere.
export JAVA_HOME="${JAVA_HOME:-/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"

APP_ID="com.tony.fasting_app"
AVD_NAME="${AVD_NAME:-fasting_pixel}"
APK_PATH="build/app/outputs/flutter-apk/app-debug.apk"
