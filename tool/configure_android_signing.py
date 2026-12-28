#!/usr/bin/env python3
"""Configure an ephemeral Android upload signing setup for CI."""
import base64
import os
import re
from pathlib import Path

required = {
    "ANDROID_UPLOAD_KEYSTORE_BASE64": os.environ.get("ANDROID_UPLOAD_KEYSTORE_BASE64", ""),
    "ANDROID_UPLOAD_KEYSTORE_PASSWORD": os.environ.get("ANDROID_UPLOAD_KEYSTORE_PASSWORD", ""),
    "ANDROID_UPLOAD_KEY_PASSWORD": os.environ.get("ANDROID_UPLOAD_KEY_PASSWORD", ""),
    "ANDROID_UPLOAD_KEY_ALIAS": os.environ.get("ANDROID_UPLOAD_KEY_ALIAS", ""),
}
missing = [name for name, value in required.items() if not value]
if missing:
    raise SystemExit("Missing required Android signing secrets: " + ", ".join(missing))

android = Path("android")
app = android / "app"
gradle_kts = app / "build.gradle.kts"
gradle_groovy = app / "build.gradle"
gradle = gradle_kts if gradle_kts.exists() else gradle_groovy
if not gradle.exists():
    raise SystemExit("Android app Gradle file not found")

try:
    keystore_bytes = base64.b64decode(required["ANDROID_UPLOAD_KEYSTORE_BASE64"], validate=True)
except Exception as exc:
    raise SystemExit("ANDROID_UPLOAD_KEYSTORE_BASE64 is not valid base64") from exc
if not keystore_bytes:
    raise SystemExit("Decoded upload keystore is empty")

keystore_path = app / "cardarena-upload.jks"
keystore_path.write_bytes(keystore_bytes)
properties = android / "key.properties"
properties.write_text(
    "storeFile=app/cardarena-upload.jks\\n"
    + "storePassword=" + required["ANDROID_UPLOAD_KEYSTORE_PASSWORD"] + "\\n"
    + "keyPassword=" + required["ANDROID_UPLOAD_KEY_PASSWORD"] + "\\n"
    + "keyAlias=" + required["ANDROID_UPLOAD_KEY_ALIAS"] + "\\n",
    encoding="utf-8",
)

source = gradle.read_text(encoding="utf-8")
if gradle.suffix == ".kts":
    imports = "import java.io.FileInputStream\\nimport java.util.Properties\\n"
    if "import java.util.Properties" not in source:
        source = imports + source
    if "val keystoreProperties = Properties()" not in source:
        marker = re.search(r"(?m)^android\\s*\\{", source)
        if not marker:
            raise SystemExit("Could not locate android { block in Kotlin Gradle file")
        setup = (
            'val keystoreProperties = Properties()\\n'
            'val keystorePropertiesFile = rootProject.file("key.properties")\\n'
            'if (keystorePropertiesFile.exists()) {\\n'
            '    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\\n'
            '}\\n\\n'
        )
        source = source[:marker.start()] + setup + source[marker.start():]
    signing = (
        'signingConfigs {\\n'
        '        create("upload") {\\n'
        '            keyAlias = keystoreProperties["keyAlias"] as String\\n'
        '            keyPassword = keystoreProperties["keyPassword"] as String\\n'
        '            storeFile = file(keystoreProperties["storeFile"] as String)\\n'
        '            storePassword = keystoreProperties["storePassword"] as String\\n'
        '        }\\n'
        '    }\\n\\n    '
    )
    if 'create("upload")' not in source:
        source, count = re.subn(r"(?m)^\\s*buildTypes\\s*\\{", lambda m: signing + m.group(0).lstrip(), source, count=1)
        if count != 1:
            raise SystemExit("Could not locate buildTypes { block in Kotlin Gradle file")
    source, count = re.subn(
        r'(buildTypes\\s*\\{[\\s\\S]*?release\\s*\\{[\\s\\S]*?)signingConfig\\s*=\\s*signingConfigs\\.getByName\\("debug"\\)',
        r'\\1signingConfig = signingConfigs.getByName("upload")',
        source,
        count=1,
    )
else:
    imports = "import java.util.Properties\\n"
    if "import java.util.Properties" not in source:
        source = imports + source
    if "def keystoreProperties = new Properties()" not in source:
        marker = re.search(r"(?m)^android\\s*\\{", source)
        if not marker:
            raise SystemExit("Could not locate android { block in Groovy Gradle file")
        setup = (
            'def keystoreProperties = new Properties()\\n'
            'def keystorePropertiesFile = rootProject.file("key.properties")\\n'
            'if (keystorePropertiesFile.exists()) {\\n'
            '    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\\n'
            '}\\n\\n'
        )
        source = source[:marker.start()] + setup + source[marker.start():]
    signing = (
        'signingConfigs {\\n'
        '        upload {\\n'
        '            keyAlias keystoreProperties["keyAlias"]\\n'
        '            keyPassword keystoreProperties["keyPassword"]\\n'
        '            storeFile file(keystoreProperties["storeFile"])\\n'
        '            storePassword keystoreProperties["storePassword"]\\n'
        '        }\\n'
        '    }\\n\\n    '
    )
    if re.search(r"(?m)^\\s*upload\\s*\\{", source) is None:
        source, count = re.subn(r"(?m)^\\s*buildTypes\\s*\\{", lambda m: signing + m.group(0).lstrip(), source, count=1)
        if count != 1:
            raise SystemExit("Could not locate buildTypes { block in Groovy Gradle file")
    source, count = re.subn(
        r'(buildTypes\\s*\\{[\\s\\S]*?release\\s*\\{[\\s\\S]*?)signingConfig\\s+signingConfigs\\.debug',
        r'\\1signingConfig signingConfigs.upload',
        source,
        count=1,
    )

if count != 1:
    raise SystemExit("Could not safely replace the release signing configuration")
gradle.write_text(source, encoding="utf-8")
print("Android upload signing configured from GitHub Secrets; private keystore is not committed.")
