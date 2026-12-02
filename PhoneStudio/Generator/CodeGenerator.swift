import Foundation

struct CodeGenerator {
    static func projectJSON(_ project: BuilderProject) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(project), let value = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return value
    }

    static func swiftAppEntry(_ project: BuilderProject) -> String {
        """
        import SwiftUI

        @main
        struct GeneratedApp: App {
            var body: some Scene {
                WindowGroup {
                    ContentView()
                }
            }
        }
        """
    }

    static func swiftContentView(_ project: BuilderProject) -> String {
        let screens = project.screens.isEmpty ? [AppScreenModel(name: "الرئيسية")] : project.screens
        var generatedScreens: [String] = []

        for (screenIndex, screen) in screens.enumerated() {
            var bodyLines: [String] = []
            for element in screen.components {
                let text = swiftEscape(element.text)
                switch element.kind {
                case .title:
                    bodyLines.append("                    Text(\"\(text)\").font(.system(size: \(Int(element.fontSize)), weight: .bold)).frame(maxWidth: .infinity, alignment: .leading)")
                case .text:
                    bodyLines.append("                    Text(\"\(text)\").font(.system(size: \(Int(element.fontSize)))).frame(maxWidth: .infinity, alignment: .leading)")
                case .button:
                    let action: String
                    switch element.action {
                    case .none: action = ""
                    case .showAlert: action = "showMessage = true"
                    case .goToNextScreen: action = "selectedScreenIndex = (selectedScreenIndex + 1) % \(screens.count)"
                    }
                    bodyLines.append("                    Button(\"\(text)\") { \(action) }.buttonStyle(.borderedProminent)")
                case .input:
                    bodyLines.append("                    TextField(\"\(text)\", text: $inputText).textFieldStyle(.roundedBorder)")
                case .image:
                    bodyLines.append("                    Image(systemName: \"photo\").resizable().scaledToFit().frame(height: 120).foregroundStyle(.secondary)")
                case .spacer:
                    bodyLines.append("                    Spacer(minLength: 18)")
                case .divider:
                    bodyLines.append("                    Divider()")
                }
            }
            if bodyLines.isEmpty { bodyLines = ["                    Text(\"شاشة فارغة\")"] }
            let screenBody = bodyLines.joined(separator: "\n")
            generatedScreens.append("""
                        VStack(spacing: 16) {
            \(screenBody)
                        }
                        .padding()
                        .tag(\(screenIndex))
            """)
        }

        return """
        import SwiftUI

        struct ContentView: View {
            @State private var inputText = ""
            @State private var showMessage = false
            @State private var selectedScreenIndex = 0

            var body: some View {
                NavigationStack {
                    TabView(selection: $selectedScreenIndex) {
        \(generatedScreens.joined(separator: "\n"))
                    }
                    .tabViewStyle(.page(indexDisplayMode: .automatic))
                    .navigationTitle("\(swiftEscape(project.name))")
                }
                .alert("تنبيه", isPresented: $showMessage) {
                    Button("حسناً", role: .cancel) { }
                } message: {
                    Text("تم تنفيذ الإجراء")
                }
            }
        }
        """
    }

    static func androidMainActivity(_ project: BuilderProject) -> String {
        let screens = project.screens.isEmpty ? [AppScreenModel(name: "الرئيسية")] : project.screens
        var buttonHandlers: [String] = []
        var buttonIndex = 0
        for screen in screens {
            for element in screen.components where element.kind == .button {
                let id = "event_button_\(buttonIndex)"
                let handler: String
                switch element.action {
                case .none:
                    handler = ""
                case .showAlert:
                    handler = "Toast.makeText(this, \"تم تنفيذ الإجراء\", Toast.LENGTH_SHORT).show();"
                case .goToNextScreen:
                    handler = "currentScreen = (currentScreen + 1) % screenViews.length; showScreen(currentScreen);"
                }
                if !handler.isEmpty {
                    buttonHandlers.append("""
                            Button \(id) = findViewById(R.id.\(id));
                            if (\(id) != null) {
                                \(id).setOnClickListener(view -> { \(handler) });
                            }
                    """)
                }
                buttonIndex += 1
            }
        }
        let screenIDs = screens.indices.map { "findViewById(R.id.screen_\($0))" }.joined(separator: ", ")
        return """
        package \(androidPackage(project.bundleIdentifier));

        import android.app.Activity;
        import android.os.Bundle;
        import android.view.View;
        import android.widget.Button;
        import android.widget.Toast;

        public class MainActivity extends Activity {
            private View[] screenViews;
            private int currentScreen = 0;

            @Override
            protected void onCreate(Bundle savedInstanceState) {
                super.onCreate(savedInstanceState);
                setContentView(R.layout.activity_main);
                screenViews = new View[] { \(screenIDs) };
                showScreen(0);
        \(buttonHandlers.joined(separator: "\n"))
            }

            private void showScreen(int index) {
                for (int i = 0; i < screenViews.length; i++) {
                    if (screenViews[i] != null) {
                        screenViews[i].setVisibility(i == index ? View.VISIBLE : View.GONE);
                    }
                }
            }
        }
        """
    }

    static func androidLayout(_ project: BuilderProject) -> String {
        let screens = project.screens.isEmpty ? [AppScreenModel(name: "الرئيسية")] : project.screens
        var buttonIndex = 0
        var screenXML: [String] = []
        for (screenIndex, screen) in screens.enumerated() {
            var views: [String] = []
            for element in screen.components {
                let text = xmlEscape(element.text)
                switch element.kind {
                case .title:
                    views.append("                <TextView android:layout_width=\"match_parent\" android:layout_height=\"wrap_content\" android:text=\"\(text)\" android:textSize=\"\(Int(element.fontSize))sp\" android:textStyle=\"bold\" android:padding=\"8dp\" />")
                case .text:
                    views.append("                <TextView android:layout_width=\"match_parent\" android:layout_height=\"wrap_content\" android:text=\"\(text)\" android:textSize=\"\(Int(element.fontSize))sp\" android:padding=\"8dp\" />")
                case .button:
                    views.append("                <Button android:id=\"@+id/event_button_\(buttonIndex)\" android:layout_width=\"match_parent\" android:layout_height=\"wrap_content\" android:text=\"\(text)\" />")
                    buttonIndex += 1
                case .input:
                    views.append("                <EditText android:layout_width=\"match_parent\" android:layout_height=\"wrap_content\" android:hint=\"\(text)\" android:inputType=\"text\" />")
                case .image:
                    views.append("                <ImageView android:layout_width=\"match_parent\" android:layout_height=\"120dp\" android:contentDescription=\"صورة\" android:src=\"@android:drawable/ic_menu_gallery\" android:scaleType=\"centerInside\" />")
                case .spacer:
                    views.append("                <Space android:layout_width=\"match_parent\" android:layout_height=\"18dp\" />")
                case .divider:
                    views.append("                <View android:layout_width=\"match_parent\" android:layout_height=\"1dp\" android:background=\"#DDDDDD\" />")
                }
            }
            if views.isEmpty {
                views.append("                <TextView android:layout_width=\"match_parent\" android:layout_height=\"wrap_content\" android:text=\"شاشة فارغة\" android:padding=\"12dp\" />")
            }
            let visibility = screenIndex == 0 ? "visible" : "gone"
            screenXML.append("""
                    <ScrollView
                        android:id="@+id/screen_\(screenIndex)"
                        android:layout_width="match_parent"
                        android:layout_height="match_parent"
                        android:visibility="\(visibility)">
                        <LinearLayout
                            android:layout_width="match_parent"
                            android:layout_height="wrap_content"
                            android:orientation="vertical"
                            android:padding="16dp">
            \(views.joined(separator: "\n"))
                        </LinearLayout>
                    </ScrollView>
            """)
        }
        return """
        <?xml version="1.0" encoding="utf-8"?>
        <FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
            android:layout_width="match_parent"
            android:layout_height="match_parent">
        \(screenXML.joined(separator: "\n"))
        </FrameLayout>
        """
    }

    static func xcodeProject(_ project: BuilderProject) -> String {
        """
        // !$*UTF8*$!
        {
            archiveVersion = 1;
            classes = {};
            objectVersion = 56;
            objects = {
                A00000000000000000000001 /* Project object */ = {
                    isa = PBXProject;
                    attributes = { BuildIndependentTargetsInParallel = 1; LastUpgradeCheck = 1600; };
                    buildConfigurationList = A00000000000000000000014 /* Build configuration list for PBXProject */;
                    compatibilityVersion = "Xcode 14.0";
                    developmentRegion = en;
                    hasScannedForEncodings = 0;
                    knownRegions = (en, Base,);
                    mainGroup = A00000000000000000000003;
                    productRefGroup = A00000000000000000000005;
                    projectDirPath = "";
                    projectRoot = "";
                    targets = (A00000000000000000000002 /* GeneratedApp */,);
                };
                A00000000000000000000002 /* GeneratedApp */ = {
                    isa = PBXNativeTarget;
                    buildConfigurationList = A00000000000000000000015 /* Build configuration list for PBXNativeTarget */;
                    buildPhases = (A00000000000000000000016, A00000000000000000000017, A00000000000000000000018,);
                    buildRules = ();
                    dependencies = ();
                    name = GeneratedApp;
                    productName = GeneratedApp;
                    productReference = A0000000000000000000000A /* GeneratedApp.app */;
                    productType = "com.apple.product-type.application";
                };
                A00000000000000000000003 = { isa = PBXGroup; children = (A00000000000000000000004, A00000000000000000000005,); sourceTree = "<group>"; };
                A00000000000000000000004 = { isa = PBXGroup; path = GeneratedApp; sourceTree = "<group>"; children = (A00000000000000000000008, A00000000000000000000009,); };
                A00000000000000000000005 = { isa = PBXGroup; name = Products; sourceTree = "<group>"; children = (A0000000000000000000000A,); };
                A00000000000000000000008 /* PhoneStudioGeneratedApp.swift */ = { isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PhoneStudioGeneratedApp.swift; sourceTree = "<group>"; };
                A00000000000000000000009 /* ContentView.swift */ = { isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ContentView.swift; sourceTree = "<group>"; };
                A0000000000000000000000A /* GeneratedApp.app */ = { isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = GeneratedApp.app; sourceTree = BUILT_PRODUCTS_DIR; };
                A0000000000000000000000B /* PhoneStudioGeneratedApp.swift in Sources */ = { isa = PBXBuildFile; fileRef = A00000000000000000000008; };
                A0000000000000000000000C /* ContentView.swift in Sources */ = { isa = PBXBuildFile; fileRef = A00000000000000000000009; };
                A00000000000000000000016 /* Sources */ = { isa = PBXSourcesBuildPhase; buildActionMask = 2147483647; files = (A0000000000000000000000B, A0000000000000000000000C,); runOnlyForDeploymentPostprocessing = 0; };
                A00000000000000000000017 /* Frameworks */ = { isa = PBXFrameworksBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; };
                A00000000000000000000018 /* Resources */ = { isa = PBXResourcesBuildPhase; buildActionMask = 2147483647; files = (); runOnlyForDeploymentPostprocessing = 0; };
                A00000000000000000000019 /* Debug */ = { isa = XCBuildConfiguration; buildSettings = { IPHONEOS_DEPLOYMENT_TARGET = 17.0; SDKROOT = iphoneos; SWIFT_VERSION = 5.0; }; name = Debug; };
                A0000000000000000000001A /* Release */ = { isa = XCBuildConfiguration; buildSettings = { IPHONEOS_DEPLOYMENT_TARGET = 17.0; SDKROOT = iphoneos; SWIFT_VERSION = 5.0; }; name = Release; };
                A0000000000000000000001B /* Debug */ = { isa = XCBuildConfiguration; buildSettings = { CODE_SIGN_STYLE = Automatic; CURRENT_PROJECT_VERSION = 1; GENERATE_INFOPLIST_FILE = YES; IPHONEOS_DEPLOYMENT_TARGET = 17.0; MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = \"\(pbxEscape(iosBundleIdentifier(project.bundleIdentifier)))\"; PRODUCT_NAME = \"$(TARGET_NAME)\"; SWIFT_VERSION = 5.0; TARGETED_DEVICE_FAMILY = \"1,2\"; }; name = Debug; };
                A0000000000000000000001C /* Release */ = { isa = XCBuildConfiguration; buildSettings = { CODE_SIGN_STYLE = Automatic; CURRENT_PROJECT_VERSION = 1; GENERATE_INFOPLIST_FILE = YES; IPHONEOS_DEPLOYMENT_TARGET = 17.0; MARKETING_VERSION = 1.0; PRODUCT_BUNDLE_IDENTIFIER = \"\(pbxEscape(iosBundleIdentifier(project.bundleIdentifier)))\"; PRODUCT_NAME = \"$(TARGET_NAME)\"; SWIFT_VERSION = 5.0; TARGETED_DEVICE_FAMILY = \"1,2\"; }; name = Release; };
                A00000000000000000000014 = { isa = XCConfigurationList; buildConfigurations = (A00000000000000000000019, A0000000000000000000001A,); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };
                A00000000000000000000015 = { isa = XCConfigurationList; buildConfigurations = (A0000000000000000000001B, A0000000000000000000001C,); defaultConfigurationIsVisible = 0; defaultConfigurationName = Release; };
            };
            rootObject = A00000000000000000000001;
        }
        """
    }

    static func makeBundle(for project: BuilderProject) -> [String: Data] {
        let json = projectJSON(project)
        let readme = buildReadme(project)
        let appID = """
        import SwiftUI
        @main
        struct GeneratedApp: App {
            var body: some Scene { WindowGroup { ContentView() } }
        }
        """
        let xcode = xcodeProject(project)
        let swiftView = swiftContentView(project)
        let androidGradle = androidBuildFile(project)
        let androidSettings = androidSettingsFile(project)
        let androidManifest = androidManifestFile(project)
        let androidMain = androidMainActivity(project)
        let androidXML = androidLayout(project)

        let files: [String: String] = [
            "project.json": json,
            "README_BUILD_AR.md": readme,
            "iOS/GeneratedApp.xcodeproj/project.pbxproj": xcode,
            "iOS/GeneratedApp/PhoneStudioGeneratedApp.swift": appID,
            "iOS/GeneratedApp/ContentView.swift": swiftView,
            "Android/settings.gradle.kts": androidSettings,
            "Android/build.gradle.kts": "plugins { id(\"com.android.application\") version \"8.7.3\" apply false }\n",
            "Android/app/build.gradle.kts": androidGradle,
            "Android/app/src/main/AndroidManifest.xml": androidManifest,
            "Android/app/src/main/java/\(androidPackage(project.bundleIdentifier).replacingOccurrences(of: ".", with: "/"))/MainActivity.java": androidMain,
            "Android/app/src/main/res/layout/activity_main.xml": androidXML,
            "Android/gradle/wrapper/gradle-wrapper.properties": "distributionBase=GRADLE_USER_HOME\ndistributionPath=wrapper/dists\nzipStoreBase=GRADLE_USER_HOME\nzipStorePath=wrapper/dists\ndistributionUrl=https\\://services.gradle.org/distributions/gradle-8.9-bin.zip\n"
        ]
        return Dictionary(uniqueKeysWithValues: files.map { ($0.key, Data($0.value.utf8)) })
    }

    private static func buildReadme(_ project: BuilderProject) -> String {
        """
        # \(project.name)

        تم إنشاء هذا المشروع بواسطة AppForge Studio.

        ## محتويات التصدير
        - `project.json`: ملف المشروع الأصلي، ويحتوي على الشاشات والعناصر والبلوكات.
        - `iOS/GeneratedApp.xcodeproj`: مشروع SwiftUI قابل للفتح في Xcode على macOS.
        - `Android/`: مشروع Android أولي باستخدام Java وGradle.

        ## بناء iOS IPA
        1. افتح `iOS/GeneratedApp.xcodeproj` في Xcode على جهاز Mac.
        2. اختر فريق التوقيع وشهادة التوزيع المناسبة.
        3. اختر جهاز iPhone ثم نفّذ Product > Archive.
        4. من Organizer اختر Distribute App ثم صدّر ملف IPA.

        لا يستطيع هذا التصدير إنشاء IPA موقّع بذاته. يتطلب ذلك Xcode وبيانات توقيع Apple صالحة.

        ## بناء Android APK
        1. ثبّت Android Studio وAndroid SDK وJDK 17 وGradle 8.9.
        2. افتح مجلد `Android` كمشروع Gradle.
        3. نفّذ `gradle assembleDebug` من مجلد المشروع.
        4. يوجد ملف APK الناتج عادة في `app/build/outputs/apk/debug/`.

        ## حدود النسخة
        - المعاينة في AppForge هي محاكاة تفاعلية لعناصر الواجهة، وليست محاكي iOS أو Android كاملاً.
        - محرك البلوكات الحالي يدعم إظهار التنبيه والانتقال إلى الشاشة التالية.
        - يولّد التصدير الواجهات لكل الشاشات في مشروعي iOS وAndroid، مع حفظ تعريف المشروع الكامل في project.json.
        """
    }

    private static func androidSettingsFile(_ project: BuilderProject) -> String {
        """
        pluginManagement {
            repositories { google(); mavenCentral(); gradlePluginPortal() }
        }
        dependencyResolutionManagement {
            repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
            repositories { google(); mavenCentral() }
        }
        rootProject.name = "\(project.name.replacingOccurrences(of: "\"", with: ""))"
        include(":app")
        """
    }

    private static func androidBuildFile(_ project: BuilderProject) -> String {
        """
        plugins { id("com.android.application") }

        android {
            namespace = "\(androidPackage(project.bundleIdentifier))"
            compileSdk = 35
            defaultConfig {
                applicationId = "\(androidPackage(project.bundleIdentifier))"
                minSdk = 23
                targetSdk = 35
                versionCode = 1
                versionName = "1.0"
            }
            compileOptions {
                sourceCompatibility = JavaVersion.VERSION_17
                targetCompatibility = JavaVersion.VERSION_17
            }
        }
        """
    }

    private static func androidManifestFile(_ project: BuilderProject) -> String {
        """
        <?xml version="1.0" encoding="utf-8"?>
        <manifest xmlns:android="http://schemas.android.com/apk/res/android">
            <application android:allowBackup="true" android:label="\(xmlEscape(project.name))" android:theme="@android:style/Theme.Material.Light.NoActionBar">
                <activity android:name=".MainActivity" android:exported="true">
                    <intent-filter>
                        <action android:name="android.intent.action.MAIN" />
                        <category android:name="android.intent.category.LAUNCHER" />
                    </intent-filter>
                </activity>
            </application>
        </manifest>
        """
    }

    private static func androidPackage(_ identifier: String) -> String {
        let parts = identifier.lowercased().split(separator: ".").map { part in
            let cleaned = part.filter { ($0 >= "a" && $0 <= "z") || ($0 >= "0" && $0 <= "9") || $0 == "_" }
            let safe = cleaned.isEmpty ? "app" : String(cleaned)
            return safe.first?.isNumber == true ? "p\(safe)" : safe
        }
        return parts.count >= 2 ? parts.joined(separator: ".") : "com.example.generatedapp"
    }

    private static func iosBundleIdentifier(_ identifier: String) -> String {
        let parts = identifier.lowercased().split(separator: ".").map { part in
            let cleaned = part.filter { ($0 >= "a" && $0 <= "z") || ($0 >= "0" && $0 <= "9") || $0 == "-" }
            let safe = cleaned.isEmpty ? "app" : String(cleaned)
            return safe.first?.isNumber == true ? "app-\(safe)" : safe
        }
        return parts.count >= 2 ? parts.joined(separator: ".") : "com.appforge.generated"
    }

    private static func swiftEscape(_ value: String) -> String {
        value.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
    }

    private static func xmlEscape(_ value: String) -> String {
        value.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }

    private static func pbxEscape(_ value: String) -> String {
        value.replacingOccurrences(of: "\\", with: "").replacingOccurrences(of: "\"", with: "")
    }
}
